import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/confirmation_dialog_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/product_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/rating_bar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/filter_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/screens/product_details_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/shipping/controllers/shipping_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/utill/images.dart';

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);

  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));

  @override
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _ProductController extends ChangeNotifier implements ProductController {
  int? deletedProductId;
  BuildContext? deleteContext;
  final List<String> calls = [];

  @override
  Future<void> deleteProduct(BuildContext context, int? productID) async {
    deletedProductId = productID;
    deleteContext = context;
    calls.add('delete:$productID');
  }

  @override
  Future<void> getStockOutProductList(int offset, String languageCode,
      {bool reload = false}) async {
    calls.add('stock:$offset:$languageCode:$reload');
  }

  @override
  Future<void> getSellerProductList(String sellerId, int offset,
      String languageCode, String search,
      {FilterModel? filterSearchModel}) async {
    calls.add(
        'seller:$sellerId:$offset:$languageCode:$search:${filterSearchModel?.reload}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ProfileController extends ChangeNotifier implements ProfileController {
  @override
  ProfileInfoModel? get userInfoModel => ProfileInfoModel(id: 77);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ShippingController extends ChangeNotifier implements ShippingController {
  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _RouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushed = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
    super.didPush(route, previousRoute);
  }
}

class _ProductHost extends StatefulWidget {
  const _ProductHost({super.key, required this.product});

  final Product product;

  @override
  State<_ProductHost> createState() => _ProductHostState();
}

class _ProductHostState extends State<_ProductHost> {
  bool _showProduct = true;

  void hideProduct() {
    setState(() {
      _showProduct = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _showProduct
        ? ProductWidget(productModel: widget.product)
        : const Text('gone');
  }
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      dividerColor: const Color(0xFFDDDDDD),
      disabledColor: const Color(0xFF98A2B3),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

Future<(_ProductController, _ProfileController)> _pumpProduct(
  WidgetTester tester,
  Product product, {
  _RouteObserver? observer,
  _ProductController? productController,
  _ProfileController? profileController,
  GlobalKey<_ProductHostState>? hostKey,
}) async {
  final products = productController ?? _ProductController();
  final profile = profileController ?? _ProfileController();
  final shipping = _ShippingController();
  addTearDown(products.dispose);
  addTearDown(profile.dispose);
  addTearDown(shipping.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ProductController>.value(value: products),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<ShippingController>.value(value: shipping),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: observer == null ? [] : [observer],
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: Scaffold(
        body: Center(
          child: hostKey == null
              ? ProductWidget(productModel: product)
              : _ProductHost(key: hostKey, product: product),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
  return (products, profile);
}

Finder _speedDialImage(String asset) => find.byWidgetPredicate((widget) =>
    widget is Image &&
    widget.image is AssetImage &&
    (widget.image as AssetImage).assetName == asset);

void main() {
  testWidgets('product card renders name, average review rating and count',
      (tester) async {
    final product = Product(
      id: 5,
      name: 'Gauze Roll',
      thumbnailFullUrl: ImageFullUrl(path: '/images/gauze.png'),
      reviewsCount: 3,
      reviews: [
        Reviews(rating: 4),
        Reviews(rating: 5),
        Reviews(rating: 3),
      ],
    );
    await _pumpProduct(tester, product);

    expect(tester.takeException(), isNull);
    expect(find.text('Gauze Roll'), findsOneWidget);
    expect(find.text('(3)'), findsOneWidget);
    final ratingBar = tester.widget<RatingBar>(find.byType(RatingBar));
    expect(ratingBar.rating, 4.0);
    final image = tester.widget<CustomImageWidget>(find.byType(CustomImageWidget));
    expect(image.image, '/images/gauze.png');
    expect(image.width, 320.0);
    expect(image.height, 320.0);
    expect(find.byType(SpeedDial), findsOneWidget);

    final speedDial = tester.widget<SpeedDial>(find.byType(SpeedDial));
    expect(speedDial.animationDuration, const Duration(milliseconds: 300));
    expect(speedDial.overlayOpacity, 0);
    expect(speedDial.icon, Icons.more_horiz);
    expect(speedDial.activeIcon, Icons.close);
    expect(speedDial.spacing, 3);
    expect(speedDial.buttonSize, const Size(35, 35));
    expect(speedDial.childrenButtonSize, const Size(45, 45));
    expect(speedDial.direction, SpeedDialDirection.left);
    expect(speedDial.closeManually, isTrue);
    expect(speedDial.renderOverlay, isTrue);
    expect(speedDial.useRotationAnimation, isTrue);
    expect(speedDial.elevation, 8);
    expect(speedDial.animationCurve, Curves.elasticInOut);
    expect(speedDial.shape, isA<StadiumBorder>());
    expect(speedDial.children, hasLength(2));
  });

  testWidgets('product without reviews renders zero rating', (tester) async {
    final product = Product(
      id: 6,
      name: 'Mask',
      reviewsCount: 0,
      reviews: const [],
    );
    await _pumpProduct(tester, product);

    expect(tester.takeException(), isNull);
    expect(find.text('Mask'), findsOneWidget);
    expect(find.text('(0)'), findsOneWidget);
    final ratingBar = tester.widget<RatingBar>(find.byType(RatingBar));
    expect(ratingBar.rating, 0);
  });

  testWidgets('tapping the product card opens product details', (tester) async {
    final observer = _RouteObserver();
    await _pumpProduct(
      tester,
      Product(id: 7, name: 'Bandage', reviews: const [], reviewsCount: 0),
      observer: observer,
    );

    await tester.tap(find.text('Bandage'));
    expect(observer.pushed, hasLength(2));
    final route = observer.pushed.last as MaterialPageRoute<dynamic>;
    final context = tester.element(find.byType(ProductWidget));
    expect(route.builder(context), isA<ProductDetailsScreen>());
    final screen = route.builder(context) as ProductDetailsScreen;
    expect(screen.productModel?.id, 7);
  });

  testWidgets('speed dial opens, sets elevation and exposes edit and delete',
      (tester) async {
    await _pumpProduct(
      tester,
      Product(id: 8, name: 'Swab', reviews: const [], reviewsCount: 0),
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(_speedDialImage(Images.editIcon), findsOneWidget);
    expect(_speedDialImage(Images.delete), findsOneWidget);
    var speedDial = tester.widget<SpeedDial>(find.byType(SpeedDial));
    expect(speedDial.elevation, 0);

    await tester.tap(find.byIcon(Icons.close), warnIfMissed: false);
    await tester.pumpAndSettle();
    speedDial = tester.widget<SpeedDial>(find.byType(SpeedDial));
    expect(speedDial.elevation, 8);
  });

  testWidgets('delete action opens confirmation and reloads product lists',
      (tester) async {
    final products = _ProductController();
    await _pumpProduct(
      tester,
      Product(id: 9, name: 'Tape', reviews: const [], reviewsCount: 0),
      productController: products,
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(_speedDialImage(Images.delete), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmationDialogWidget), findsOneWidget);
    expect(find.text('are_you_sure_want_to_delete_this_product'), findsOneWidget);
    expect(find.text('yes'), findsOneWidget);
    expect(find.text('no'), findsOneWidget);

    await tester.tap(find.text('yes'));
    await tester.pump();

    expect(products.deletedProductId, 9);
    expect(products.deleteContext, isNotNull);
    expect(Provider.of<ProductController>(products.deleteContext!, listen: false),
        same(products));
    expect(products.calls, [
      'delete:9',
      'stock:1:en:false',
      'seller:77:1:en::true',
    ]);
  });

  testWidgets('product card renders when server omits reviews', (tester) async {
    final product = Product(id: 11, name: 'No reviews payload', reviewsCount: 2);
    await _pumpProduct(tester, product);

    expect(tester.takeException(), isNull);
    expect(find.text('No reviews payload'), findsOneWidget);
    expect(find.text('(2)'), findsOneWidget);
    expect(tester.widget<RatingBar>(find.byType(RatingBar)).rating, 0);
  });

  testWidgets('product card treats a missing review rating as zero',
      (tester) async {
    final product = Product(
      id: 12,
      name: 'Rated',
      reviewsCount: 2,
      reviews: [Reviews(), Reviews(rating: 4)],
    );
    await _pumpProduct(tester, product);

    expect(tester.takeException(), isNull);
    expect(find.text('Rated'), findsOneWidget);
    expect(tester.widget<RatingBar>(find.byType(RatingBar)).rating, 2.0);
  });

  testWidgets('pending delete action is skipped after product card is disposed',
      (tester) async {
    final products = _ProductController();
    final hostKey = GlobalKey<_ProductHostState>();
    await _pumpProduct(
      tester,
      Product(id: 13, name: 'Disposed', reviews: const [], reviewsCount: 0),
      productController: products,
      hostKey: hostKey,
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(_speedDialImage(Images.delete), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    hostKey.currentState!.hideProduct();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('gone'), findsOneWidget);
    expect(find.byType(ConfirmationDialogWidget), findsNothing);
    expect(products.calls, isEmpty);
  });

  testWidgets('pending edit navigation is skipped after product card is disposed',
      (tester) async {
    final observer = _RouteObserver();
    final hostKey = GlobalKey<_ProductHostState>();
    await _pumpProduct(
      tester,
      Product(id: 14, name: 'Gone edit', reviews: const [], reviewsCount: 0),
      observer: observer,
      hostKey: hostKey,
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(_speedDialImage(Images.editIcon), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    hostKey.currentState!.hideProduct();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.takeException(), isNull);
    expect(find.text('gone'), findsOneWidget);
    expect(observer.pushed, hasLength(1));
  });

  testWidgets('delete confirmation no action closes without deleting',
      (tester) async {
    final products = _ProductController();
    await _pumpProduct(
      tester,
      Product(id: 10, name: 'Gel', reviews: const [], reviewsCount: 0),
      productController: products,
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(_speedDialImage(Images.delete), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmationDialogWidget), findsOneWidget);
    await tester.tap(find.text('no'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmationDialogWidget), findsNothing);
    expect(products.deletedProductId, isNull);
    expect(products.calls, isEmpty);
  });
}
