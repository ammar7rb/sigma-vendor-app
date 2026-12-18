import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:readmore/readmore.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart'
    show Customer;
import 'package:sixvalley_vendor_app/features/product/widgets/product_review_item_widget.dart';
import 'package:sixvalley_vendor_app/features/review/controllers/product_review_controller.dart';
import 'package:sixvalley_vendor_app/features/review/domain/models/review_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash({bool reviewReply = true})
      : super(serviceInterface: _SplashService()) {
    _config.reviewReplyStatus = reviewReply;
  }

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel get configModel => _config;

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _Review extends ChangeNotifier implements ProductReviewController {
  _Review(this.list);

  final List<ReviewModel> list;
  final List<({int? reviewId, int status, int? index, bool fromProduct})>
      toggles = [];

  @override
  List<ReviewModel> get productReviewList => list;

  @override
  Future<void> reviewStatusOnOff(BuildContext context, int? reviewId,
      int status, int? index,
      {bool fromProduct = false}) async {
    toggles.add((
      reviewId: reviewId,
      status: status,
      index: index,
      fromProduct: fromProduct,
    ));
    if (index != null) {
      list[index].status = status;
    }
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

ReviewModel _review({
  int? id = 1,
  int? orderId = 42,
  String? comment = 'Great product',
  double rating = 4.5,
  int status = 1,
  String? createdAt,
  Customer? customer,
  List<ImageFullUrl>? attachments,
  Reply? reply,
}) =>
    ReviewModel(
      id: id,
      productId: 9,
      orderId: orderId,
      comment: comment,
      rating: rating,
      status: status,
      createdAt: createdAt,
      customer: customer,
      attachmentFullUrl: attachments,
      reply: reply,
    );

class _Harness {
  _Harness(this.localization, this.review, this.models);
  final AppLocalization localization;
  final _Review review;
  final List<ReviewModel> models;
}

Future<_Harness> _pump(
    WidgetTester tester, ReviewModel model, {
    bool reviewReply = true,
  }) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash(reviewReply: reviewReply);
  final models = [model];
  final review = _Review(models);
  addTearDown(splash.dispose);
  addTearDown(review.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ProductReviewController>.value(value: review),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: light,
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        LoadedLocale(localization),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProductReviewItemWidget(
            reviewModel: model,
            index: 0,
            productId: 9,
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return _Harness(localization, review, models);
}

void main() {
  testWidgets('a malformed review date does not hide the review', (tester) async {
    await _pump(tester, _review(createdAt: 'not-a-date'));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('#42'), findsOneWidget);
  });

  testWidgets('review item renders customer, order, rating, comment and menu',
      (tester) async {
    const createdAt = '2026-01-02 10:30:00';
    final model = _review(
      createdAt: createdAt,
      customer: Customer(fName: 'Mona', lName: 'Ali'),
      attachments: null,
    );
    final harness = await _pump(tester, model);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.text('Mona Ali'), findsOneWidget);
    expect(find.textContaining('#42'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.byType(ReadMoreText), findsOneWidget);
    expect(find.text('Great product'), findsOneWidget);
    expect(
        find.text(DateConverter.formatTimeDateShort(
            DateTime.parse(createdAt))),
        findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text(tr('statuss')!), findsOneWidget);
    expect(find.text(tr('review_reply')!), findsOneWidget);
    expect(find.text(tr('view_reply')!), findsNothing);
    expect(find.byType(FlutterSwitch), findsOneWidget);

    final toggle = tester.widget<FlutterSwitch>(find.byType(FlutterSwitch));
    toggle.onToggle(false);
    await tester.pumpAndSettle();
    expect(harness.review.toggles.single.reviewId, 1);
    expect(harness.review.toggles.single.status, 0);
    expect(harness.review.toggles.single.index, 0);
    expect(harness.review.toggles.single.fromProduct, isTrue);
    expect(harness.models.single.status, 0);
  });

  testWidgets('review reply menu item is hidden when reply is disabled',
      (tester) async {
    final model = _review(
      customer: Customer(fName: 'Mona', lName: 'Ali'),
    );
    final harness = await _pump(tester, model, reviewReply: false);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterSwitch), findsOneWidget);
    expect(find.text(tr('statuss')!), findsOneWidget);
    expect(find.text(tr('review_reply')!), findsNothing);
    expect(find.text(tr('view_reply')!), findsNothing);
  });

  testWidgets('missing customer, comment, order and date hide their blocks',
      (tester) async {
    final model = _review(
      orderId: null,
      comment: null,
      createdAt: null,
      customer: null,
    );
    final harness = await _pump(tester, model);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.text(tr('customer_not_available')!), findsOneWidget);
    expect(find.byType(ReadMoreText), findsNothing);
    expect(find.textContaining('${tr('order')}#'), findsNothing);
    expect(find.textContaining('#42'), findsNothing);
  });

  testWidgets('existing reply changes the reply menu label',
      (tester) async {
    final model = _review(
      customer: Customer(fName: 'Mona', lName: 'Ali'),
      reply: Reply(id: 3, reviewId: 1, replyText: 'Thanks'),
    );
    final harness = await _pump(tester, model);
    final tr = harness.localization.translate;
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text(tr('view_reply')!), findsOneWidget);
    expect(find.text(tr('review_reply')!), findsNothing);
  });

  testWidgets('attachments render an image strip', (tester) async {
    final model = _review(
      customer: Customer(fName: 'Mona', lName: 'Ali'),
      attachments: [ImageFullUrl(path: 'https://example.invalid/a.png')],
    );
    await _pump(tester, model);
    expect(tester.takeException(), isNull);
    expect(find.byType(FadeInImage), findsOneWidget);
  });
}
