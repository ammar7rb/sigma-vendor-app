import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/rating_bar_widget.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/widgets/product_details_review_widget.dart';
import 'package:sixvalley_vendor_app/features/review/controllers/product_review_controller.dart';
import 'package:sixvalley_vendor_app/features/review/domain/models/product_review_model.dart';
import 'package:sixvalley_vendor_app/features/review/domain/models/review_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake() : super(serviceInterface: _SplashServiceFake());
  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right'
   ..reviewReplyStatus = true;

  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _ReviewFake extends ChangeNotifier implements ProductReviewController {
  _ReviewFake(this.model, this.reviews);
  ProductReviewModel? model;
  List<ReviewModel> reviews;
  final List<({int offset, int? productId, bool reload})> fetches = [];

  @override
  ProductReviewModel? get productReviewModel => model;
  @override
  List<ReviewModel> get productReviewList => reviews;
  @override
  Future<void> getProductWiseReviewList(BuildContext context, int offset,
      int? productId,
      {bool reload = false}) async {
    fetches.add((offset: offset, productId: productId, reload: reload));
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

ReviewModel _review({String comment = 'Great product'}) => ReviewModel(
      id: 1,
      productId: 9,
      orderId: 42,
      comment: comment,
      rating: 4.5,
      status: 1,
      createdAt: '2026-01-02 10:30:00',
      customer: Customer(fName: 'Mona', lName: 'Ali'),
    );

Future<_ReviewFake> _pump(
  WidgetTester tester,
  ProductReviewModel? model, {
  List<ReviewModel>? reviews,
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final review = _ReviewFake(model, reviews ?? const []);
  final splash = _SplashFake();
  addTearDown(review.dispose);
  addTearDown(splash.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ProductReviewController>.value(value: review),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: light,
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: ProductReviewWidget(
            productModel: Product(id: 9, name: 'Product'),
          ),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return review;
}

void main() {
  testWidgets('renders average rating, star percentages and review list',
      (tester) async {
    final model = ProductReviewModel(
      totalSize: 1,
      limit: '10',
      offset: '1',
      averageRating: '4.2',
      groupWiseRating: [
        GroupWiseRating(rating: 5, total: 2),
        GroupWiseRating(rating: 4, total: 2),
        GroupWiseRating(rating: 3, total: 2),
        GroupWiseRating(rating: 2, total: 2),
        GroupWiseRating(rating: 1, total: 2),
      ],
      reviews: [_review()],
    );
    final fake = await _pump(tester, model, reviews: [_review()]);

    expect(tester.takeException(), isNull);
    expect(find.text('4.2'), findsOneWidget);
    expect(find.text('1 reviews'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('32%'), findsOneWidget);
    expect(find.text('24%'), findsOneWidget);
    expect(find.text('16%'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    expect(find.text('review_list'), findsOneWidget);
    expect(find.text('Mona Ali'), findsOneWidget);
    expect(find.text('Great product'), findsOneWidget);

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    expect(fake.fetches.single.offset, 1);
    expect(fake.fetches.single.productId, 9);
    expect(fake.fetches.single.reload, isFalse);
  });

  testWidgets('shows a spinner while the review model is null', (tester) async {
    await _pump(tester, null, settle: false);
    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('review_list'), findsNothing);
  });

  testWidgets('shows the empty state when there are no reviews', (tester) async {
    final model = ProductReviewModel(
      totalSize: 0,
      limit: '10',
      offset: '1',
      averageRating: '0',
      groupWiseRating: [],
      reviews: [],
    );
    await _pump(tester, model);
    expect(tester.takeException(), isNull);
    expect(find.text('no_reviews_found'), findsOneWidget);
    expect(find.text('review_list'), findsNothing);
    expect(find.text('0 reviews'), findsOneWidget);
  });

  testWidgets('disposes its single child scroll controller on unmount',
      (tester) async {
    final model = ProductReviewModel(
      totalSize: 0,
      limit: '10',
      offset: '1',
      averageRating: '0',
      groupWiseRating: [],
      reviews: [],
    );
    await _pump(tester, model);
    final controller = tester
        .widgetList<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .map((view) => view.controller)
        .firstWhere((controller) => controller != null)!;
    await tester.pumpWidget(const SizedBox());
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });

  testWidgets('tolerates a malformed average rating value', (tester) async {
    final model = ProductReviewModel(
      totalSize: 0,
      limit: '10',
      offset: '1',
      averageRating: 'not-a-number',
      groupWiseRating: [],
      reviews: [],
    );
    await _pump(tester, model);
    expect(tester.takeException(), isNull);
    expect(
        tester
            .widget<RatingBarIndicatorWidget>(
                find.byType(RatingBarIndicatorWidget))
            .rating,
        0);
  });

  testWidgets('tolerates a review payload without group-wise-rating',
      (tester) async {
    final model = ProductReviewModel(
      totalSize: 0,
      limit: '10',
      offset: '1',
      averageRating: '0',
      groupWiseRating: null,
      reviews: [],
    );
    await _pump(tester, model);
    expect(tester.takeException(), isNull);
    expect(find.text('0 reviews'), findsOneWidget);
    expect(find.text('no_reviews_found'), findsOneWidget);
  });
}
