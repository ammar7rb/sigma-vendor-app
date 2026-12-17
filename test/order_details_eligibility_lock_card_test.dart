import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/vendor_eligibility_view.dart';

Widget _wrapRtlApp(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets(
      'VendorEligibilityLockCard unsubscribed shows title, locked label, amount, CTA, and fires onTap',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrapRtlApp(
      VendorEligibilityLockCard(
        title: 'طلب رقم #101',
        summary: const {
          'details_locked': true,
          'restricted_amount': 245.5,
        },
        subscribed: false,
        onTap: () => tapped = true,
      ),
    ));

    expect(find.text('طلب رقم #101'), findsOneWidget);
    expect(find.text('مستحقاتك من الطلب'), findsOneWidget);
    expect(find.text('245.50 ج.م'), findsOneWidget);
    expect(find.text('اشترك واقبل'), findsOneWidget);
    expect(
      find.text('الطلب غير متاح لأن المنتج غير موجود في مساحة إعلانية'),
      findsNothing,
    );

    await tester.tap(find.text('طلب رقم #101'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets(
      'VendorEligibilityLockCard subscribed hides subscribe CTA and renders message plus action widget',
      (tester) async {
    var actionTapped = false;
    await tester.pumpWidget(_wrapRtlApp(
      VendorEligibilityLockCard(
        summary: const {
          'details_locked': false,
          'restricted_amount': null,
        },
        subscribed: true,
        action: ElevatedButton(
          onPressed: () => actionTapped = true,
          child: const Text('أضف لمساحة'),
        ),
      ),
    ));

    expect(find.text('الجزء المقيد'), findsOneWidget);
    expect(find.text('0.00 ج.م'), findsOneWidget);
    expect(find.text('اشترك واقبل'), findsNothing);
    expect(
      find.text('الطلب غير متاح لأن المنتج غير موجود في مساحة إعلانية'),
      findsOneWidget,
    );
    expect(find.text('أضف لمساحة'), findsOneWidget);

    await tester.tap(find.text('أضف لمساحة'));
    await tester.pump();
    expect(actionTapped, isTrue);
  });

  testWidgets(
      'VendorEligibilityView partial lock renders stage chips, lines, and shipping address card',
      (tester) async {
    await tester.pumpWidget(_wrapRtlApp(
      VendorEligibilityView(
        order: const {
          'id': 88,
          'order_status': 'processing',
          'fulfillment_eligibility': {
            'details_locked': false,
            'partially_locked': true,
            'restricted_amount': 90,
            'accessible_amount': 210.25,
          },
          'order_details': [
            {
              'qty': 3,
              'price': 70,
              'product_details': {'name': 'جهاز ضغط'},
            },
          ],
          'shipping_address_data': {
            'contact_person_name': 'أحمد علي',
            'phone': '01012345678',
            'address': 'القاهرة، مدينة نصر',
          },
        },
        onRefresh: () {},
      ),
    ));

    expect(find.text('الجزء المقيد'), findsOneWidget);
    expect(find.text('90.00 ج.م'), findsOneWidget);
    expect(find.text('الجزء المتاح: 210.25 ج.م'), findsOneWidget);
    expect(find.text('قبول وتجهيز'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(3));
    expect(find.text('جهاز ضغط'), findsOneWidget);
    expect(find.text('الكمية: 3 — سعر التوريد: 70 ج.م'), findsOneWidget);
    expect(find.text('بيانات تسليم الجزء المتاح'), findsOneWidget);
    expect(find.text('أحمد علي'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('القاهرة، مدينة نصر'), findsOneWidget);
  });
}
