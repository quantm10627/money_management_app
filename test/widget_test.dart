import 'package:expense_app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Khung app có 2 tab Giao dịch và Ngân sách', (tester) async {
    await tester.pumpWidget(const ExpenseApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Ngân sách'), findsWidgets);

    await tester.tap(find.byIcon(Icons.pie_chart_outline));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Ngân sách'), findsOneWidget);
  });
}
