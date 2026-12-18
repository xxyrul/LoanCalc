import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loan_calc/main.dart';
import 'package:loan_calc/widgets/expressive_floating_nav_bar.dart';

void main() {
  testWidgets('LoanCalc Material 3 Expressive smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LoanCalcApp());
    await tester.pump();

    expect(find.text('Loan'), findsOneWidget);
    expect(find.text('Calc'), findsOneWidget);
    expect(find.byType(ExpressiveFloatingNavBar), findsOneWidget);
    expect(find.byIcon(Icons.share_rounded), findsOneWidget);
  });
}
