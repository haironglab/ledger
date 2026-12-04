import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_app/ui/month_switcher.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (year, month, disabled, enabled, adjacent) in [
    (2000, 1, '上个月', '下个月', (2000, 2)),
    (2100, 12, '下个月', '上个月', (2100, 11)),
  ]) {
    testWidgets('constrains month navigation at $year-$month', (tester) async {
      (int, int)? selection;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MonthSwitcher(
              year: year,
              month: month,
              onChanged: (y, m) => selection = (y, m),
            ),
          ),
        ),
      );

      final disabledButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip(disabled),
          matching: find.byType(IconButton),
        ),
      );
      expect(disabledButton.onPressed, isNull);
      await tester.tap(find.byTooltip(enabled));
      expect(selection, adjacent);
      await tester.tap(find.text('$year年$month月'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });
  }
}
