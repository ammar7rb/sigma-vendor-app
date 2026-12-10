import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/order/widgets/new_order_alert.dart';

void main() {
  testWidgets(
      'reminds after auto-hide and shows a different order after dismissal',
      (tester) async {
    var opened = 0;
    Future<void> show(Set<String> ids) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: NewOrderAlert(orderIds: ids, onOpen: () => opened++),
          ),
        ));
    final alert = find.byIcon(Icons.notifications_none);

    await show({'first'});
    expect(alert, findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    expect(alert, findsNothing);
    await tester.pump(const Duration(minutes: 9, seconds: 45));
    expect(alert, findsOneWidget);

    await tester.tap(find.byType(TextButton));
    await tester.pump(const Duration(minutes: 10));
    expect(alert, findsNothing);

    await show({'second'});
    expect(alert, findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(opened, 1);
    expect(alert, findsNothing);
  });
}
