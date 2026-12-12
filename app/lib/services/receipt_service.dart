import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aibot/config/app_config.dart';
import 'package:aibot/models/expense.dart';

class ReceiptService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<File> _compressImage(File file) async {
    final tempDir = await getTemporaryDirectory();
    final targetPath =
        '${tempDir.path}/receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final compressed = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      minWidth: 1600,
      minHeight: 1600,
      quality: 80,
      format: CompressFormat.jpeg,
    );

    if (compressed == null) {
      return file;
    }
    return File(compressed.path);
  }

  Future<Expense> uploadAndExtract(File rawImageFile) async {
    final user = _client.auth.currentUser;
    final token = _client.auth.currentSession?.accessToken;

    if (user == null || token == null) {
      throw Exception('You must be signed in to scan receipts.');
    }

    // 1. Compress image on-device (<=1600px, JPEG 80%)
    final compressedFile = await _compressImage(rawImageFile);

    // 2. Upload to Supabase Storage under {user_id}/{timestamp}.jpg
    final storagePath =
        '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

    await _client.storage.from('receipts').upload(
          storagePath,
          compressedFile,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    // 3. Call FastAPI /extract endpoint
    final uri = Uri.parse('${AppConfig.backendBaseUrl}/extract');
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'image_path': storagePath}),
        )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode != 201 && response.statusCode != 200) {
      String detail = 'Extraction failed (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['detail'] != null) {
          detail = decoded['detail'].toString();
        }
      } catch (_) {}
      throw Exception(detail);
    }

    final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
    return Expense.fromJson(jsonMap);
  }

  Future<List<Expense>> fetchExpenses() async {
    final data = await _client
        .from('expenses')
        .select()
        .order('receipt_date', ascending: false)
        .order('created_at', ascending: false);

    return (data as List<dynamic>)
        .map((row) => Expense.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<Expense> updateExpense(Expense expense) async {
    final updated = await _client
        .from('expenses')
        .update({
          'merchant': expense.merchant,
          'receipt_date': expense.receiptDate,
          'subtotal': expense.subtotal,
          'tax': expense.tax,
          'total': expense.total,
          'currency': expense.currency,
          'needs_review': expense.needsReview,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', expense.id)
        .select()
        .single();

    return Expense.fromJson(Map<String, dynamic>.from(updated));
  }

  Future<void> deleteExpense(Expense expense) async {
    await _client.from('expenses').delete().eq('id', expense.id);
    if (expense.imageUrl.isNotEmpty) {
      await _client.storage.from('receipts').remove([expense.imageUrl]);
    }
  }

  Future<String?> getSignedReceiptUrl(String storagePath) async {
    if (storagePath.isEmpty) return null;
    try {
      return await _client.storage
          .from('receipts')
          .createSignedUrl(storagePath, 600);
    } catch (_) {
      return null;
    }
  }
}
