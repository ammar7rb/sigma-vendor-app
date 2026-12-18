import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/order/widgets/new_order_alert.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

class _LoadedLocale extends LocalizationsDelegate<AppLocalization> {
  const _LoadedLocale(this.value);
  final AppLocalization value;
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) => SynchronousFuture(value);
  @override
  bool shouldReload(_LoadedLocale old) => false;
}

void main() {
  testWidgets('shows plural count, live region and reacts to order id changes',
      (tester) async {
    final locale = AppLocalization(const Locale('en'));
    await tester.runAsync(locale.load);
    var opened = 0;
    Future<void> show(Set<String> ids) => tester.pumpWidget(MaterialApp(
          localizationsDelegates: [_LoadedLocale(locale)],
          home: Scaffold(
            body: NewOrderAlert(orderIds: ids, onOpen: () => opened++),
          ),
        ));
    final alert = find.byIcon(Icons.notifications_none);

    await show({'a', 'b'});
    expect(find.text('You have 2 new orders'), findsOneWidget);
    final semantics = tester.widget<Semantics>(find
        .ancestor(
            of: find.text('You have 2 new orders'),
            matching: find.byType(Semantics))
        .first);
    expect(semantics.properties.liveRegion, isTrue);
    expect(find.byTooltip('Close'), findsOneWidget);

    // Removing one visible id keeps the remaining one visible.
    await show({'a'});
    expect(find.text('You have a new order'), findsOneWidget);

    // Adding a new id restarts the alert with both visible ids.
    await show({'a', 'c'});
    expect(find.text('You have 2 new orders'), findsOneWidget);
    expect(alert, findsOneWidget);

    // Removing every order id clears the alert.
    await show({});
    expect(alert, findsNothing);

    // Restoring a previously visible id shows the order again.
    await show({'a'});
    expect(find.text('You have a new order'), findsOneWidget);
  });

  testWidgets('close and open buttons acknowledge orders until a new one arrives',
      (tester) async {
    final locale = AppLocalization(const Locale('en'));
    await tester.runAsync(locale.load);
    var opened = 0;
    Future<void> show(Set<String> ids) => tester.pumpWidget(MaterialApp(
          localizationsDelegates: [_LoadedLocale(locale)],
          home: Scaffold(
            body: NewOrderAlert(orderIds: ids, onOpen: () => opened++),
          ),
        ));
    final alert = find.byIcon(Icons.notifications_none);

    await show({'x'});
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(alert, findsNothing);

    // Same id after acknowledgement stays hidden.
    await show({'x'});
    expect(alert, findsNothing);

    // A new id beside the acknowledged one only shows the new one.
    await show({'x', 'y'});
    expect(find.text('You have a new order'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(opened, 1);
    expect(alert, findsNothing);

    await show({'x', 'y'});
    expect(alert, findsNothing);

    await show({'z'});
    expect(find.text('You have a new order'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(alert, findsNothing);
    await show({'z'});
    expect(alert, findsNothing);
  });

  testWidgets('dispose cancels pending auto-hide and reminder timers',
      (tester) async {
    final locale = AppLocalization(const Locale('en'));
    await tester.runAsync(locale.load);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: [_LoadedLocale(locale)],
      home: Scaffold(
        body: NewOrderAlert(orderIds: const {'a'}, onOpen: () {}),
      ),
    ));
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(minutes: 10));
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.notifications_none), findsNothing);
  });
}
