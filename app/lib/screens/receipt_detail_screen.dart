import 'package:material_ui/material_ui.dart';
import 'package:aibot/models/expense.dart';
import 'package:aibot/services/receipt_service.dart';

class ReceiptDetailScreen extends StatefulWidget {
  final Expense expense;
  final ReceiptService? receiptService;

  const ReceiptDetailScreen({
    super.key,
    required this.expense,
    this.receiptService,
  });

  @override
  State<ReceiptDetailScreen> createState() => _ReceiptDetailScreenState();
}

class _ReceiptDetailScreenState extends State<ReceiptDetailScreen> {
  late final ReceiptService _receiptService;
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _subtotalCtrl;
  late final TextEditingController _taxCtrl;
  late final TextEditingController _totalCtrl;
  late bool _needsReview;

  bool _isSaving = false;
  String? _signedImageUrl;

  @override
  void initState() {
    super.initState();
    _receiptService = widget.receiptService ?? ReceiptService();
    _merchantCtrl = TextEditingController(text: widget.expense.merchant ?? '');
    _dateCtrl = TextEditingController(text: widget.expense.receiptDate ?? '');
    _subtotalCtrl = TextEditingController(
      text: widget.expense.subtotal?.toStringAsFixed(2) ?? '',
    );
    _taxCtrl = TextEditingController(
      text: widget.expense.tax?.toStringAsFixed(2) ?? '',
    );
    _totalCtrl = TextEditingController(
      text: widget.expense.total.toStringAsFixed(2),
    );
    _needsReview = widget.expense.needsReview;
    _loadPreviewImage();
  }

  Future<void> _loadPreviewImage() async {
    final url = await _receiptService.getSignedReceiptUrl(
      widget.expense.imageUrl,
    );
    if (mounted && url != null) {
      setState(() => _signedImageUrl = url);
    }
  }

  @override
  void dispose() {
    _merchantCtrl.dispose();
    _dateCtrl.dispose();
    _subtotalCtrl.dispose();
    _taxCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    try {
      final updated = widget.expense.copyWith(
        merchant: _merchantCtrl.text.trim().isEmpty
            ? null
            : _merchantCtrl.text.trim(),
        receiptDate: _dateCtrl.text.trim().isEmpty
            ? null
            : _dateCtrl.text.trim(),
        subtotal: double.tryParse(_subtotalCtrl.text.trim()),
        tax: double.tryParse(_taxCtrl.text.trim()),
        total: double.tryParse(_totalCtrl.text.trim()) ?? widget.expense.total,
        needsReview: false,
      );

      await _receiptService.updateExpense(updated);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save changes. Check date format (YYYY-MM-DD).',
          ),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete receipt?'),
        content: const Text(
          'This will permanently remove the expense record and receipt photo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB91C1C),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await _receiptService.deleteExpense(widget.expense);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete expense.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Details'),
        actions: [
          IconButton(
            tooltip: 'Delete expense',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFB91C1C),
            ),
            onPressed: _isSaving ? null : _confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (_needsReview) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFB45309),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Some fields were uncertain. Please verify and tap Save Changes.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF92400E),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_signedImageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 180,
                width: double.infinity,
                color: const Color(0xFFE2E8F0),
                child: Image.network(
                  _signedImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Summary Fields',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _merchantCtrl,
                  decoration: const InputDecoration(labelText: 'Merchant'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Receipt Date (YYYY-MM-DD)',
                    hintText: '2026-12-10',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _subtotalCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Subtotal',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _taxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Tax'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _totalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    labelText: 'Total (${widget.expense.currency})',
                  ),
                ),
              ],
            ),
          ),
          if (widget.expense.lineItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Line Items (${widget.expense.lineItems.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...widget.expense.lineItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity}x ${item.name}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                          Text(
                            item.price.toStringAsFixed(2),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: Color(0xFF0F172A),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveChanges,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Changes'),
            ),
          ),
        ],
      ),
    );
  }
}
