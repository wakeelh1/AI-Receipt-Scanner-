import 'package:flutter_test/flutter_test.dart';
import 'package:aibot/main.dart';
import 'package:aibot/models/expense.dart';
import 'package:aibot/screens/auth_screen.dart';
import 'package:aibot/screens/receipt_detail_screen.dart';
import 'package:aibot/services/auth_service.dart';
import 'package:aibot/services/receipt_service.dart';
import 'package:material_ui/material_ui.dart';

class FakeAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeReceiptService implements ReceiptService {
  @override
  Future<String?> getSignedReceiptUrl(String storagePath) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Expense.fromJson parses structured receipt payload accurately', () {
    final sampleJson = {
      'id': 'exp-101',
      'user_id': 'user-1',
      'merchant': 'Demo Coffee Roasters',
      'receipt_date': '2026-12-10',
      'line_items': [
        {'name': 'Iced Latte', 'quantity': 1, 'price': 4.50},
        {'name': 'Almond Croissant', 'quantity': 1, 'price': 3.75},
      ],
      'subtotal': 8.25,
      'tax': 0.66,
      'total': 8.91,
      'currency': 'USD',
      'image_url': 'user-1/receipt.jpg',
      'needs_review': false,
      'created_at': '2026-12-10T10:00:00Z',
    };

    final expense = Expense.fromJson(sampleJson);

    expect(expense.merchant, 'Demo Coffee Roasters');
    expect(expense.lineItems.length, 2);
    expect(expense.total, 8.91);
    expect(expense.needsReview, isFalse);
  });

  testWidgets('AuthScreen renders login form and toggles to sign up',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ReceiptIntelligenceApp(
        homeOverride: AuthScreen(authService: FakeAuthService()),
      ),
    );

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('ReceiptDetailScreen displays review banner and line items',
      (WidgetTester tester) async {
    const sampleExpense = Expense(
      id: 'exp-102',
      userId: 'user-1',
      merchant: 'Corner Bakery',
      receiptDate: '2026-12-10',
      lineItems: [
        LineItem(name: 'Sourdough Loaf', quantity: 1, price: 6.50),
      ],
      total: 6.50,
      currency: 'USD',
      imageUrl: 'user-1/bakery.jpg',
      needsReview: true,
      createdAt: '2026-12-10T12:00:00Z',
    );

    await tester.pumpWidget(
      ReceiptIntelligenceApp(
        homeOverride: ReceiptDetailScreen(
          expense: sampleExpense,
          receiptService: FakeReceiptService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Some fields were uncertain. Please verify and tap Save Changes.'),
      findsOneWidget,
    );
    expect(find.text('1x Sourdough Loaf'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
  });
}
