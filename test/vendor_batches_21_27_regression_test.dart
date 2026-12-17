import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_seo_screen.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/genara_setup_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/notification/controllers/notification_controller.dart';
import 'package:sixvalley_vendor_app/features/notification/domain/services/notification_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/show_on_map_dialog_widget.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/refund/domain/models/refund_details_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : _values = _load(locale.languageCode);

  static Map<String, dynamic> _load(String code) {
    final map = jsonDecode(
            File('assets/language/$code.json').readAsStringSync())
        as Map<String, dynamic>;
    final extra = File('assets/language/vendor_workspace_$code.json');
    if (extra.existsSync()) {
      map.addAll(jsonDecode(extra.readAsStringSync()) as Map<String, dynamic>);
    }
    return map;
  }

  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeNotificationService implements NotificationServiceInterface {
  final List<Completer<ApiResponse>> listCalls = [];
  final Map<int, Completer<ApiResponse>> auctionCalls = {};
  bool throwOnAuction = false;
  ApiResponse? markSeenResponse;

  @override
  Future<ApiResponse> getNotificationList(int offset) {
    final c = Completer<ApiResponse>();
    listCalls.add(c);
    return c.future;
  }

  @override
  Future<ApiResponse> getAuctionNotificationList({int limit = 10, int offset = 1}) async {
    if (throwOnAuction) throw Exception('offline');
    final c = Completer<ApiResponse>();
    auctionCalls[offset] = c;
    return c.future;
  }

  @override
  Future<ApiResponse> markAuctionNotificationSeen({int? id}) async {
    return markSeenResponse ??
        ApiResponse.withSuccess(Response(
          requestOptions: RequestOptions(path: '/seen'),
          statusCode: 200,
          data: 'non-map-payload',
        ));
  }

  @override
  Future<ResponseModel> seenNotification(int id) async =>
      ResponseModel(true, 'ok');
}

class _FakeProductService extends Fake implements AddProductServiceInterface {
  int addProductCalls = 0;
  Product? lastSubmittedProduct;

  @override
  Future<dynamic> addProduct(
    Product product,
    AddProductModel addProduct,
    Map<String, dynamic> attributes,
    List<Map<String, dynamic>>? productImages,
    String? thumbnail,
    String? metaImage,
    bool isAdd,
    bool isActiveColor,
    List<ColorImage> colorImageObject,
    List<String?> tags,
    String? digitalFileReady,
    DigitalVariationModel? digitalVariationModel,
    bool? isDigitalVariationActive,
    String? token,
  ) async {
    addProductCalls++;
    lastSubmittedProduct = product;
    return ApiResponse.withError('stop-on-screen');
  }
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel => cfg.ConfigModel(
        languageList: [cfg.Language(code: 'ar')],
        currencyList: [cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0)],
        systemDefaultCurrency: 1,
        currencyModel: 'single_currency',
        decimalPointSettings: 2,
      );
  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get defaultCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);
  @override
  List<cfg.ColorList>? get colorList => const [];
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeAi extends Fake with ChangeNotifier implements AiController {
  @override
  bool get requestTypeImage => false;
  @override
  bool get addProductMetaScreenLoading => false;
  @override
  GeneralSetupModel? get generalSetupModel => null;
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'vendor-token';
}

class _FakeDigital extends Fake
    with ChangeNotifier
    implements DigitalProductController {
  @override
  int get digitalProductTypeIndex => 0;
  @override
  List<String> get selectedDigitalVariation => const [];
  @override
  File? get selectedFileForImport => null;
  @override
  void emptyDigitalProductData() {}
}

class _FakeTax extends Fake with ChangeNotifier implements AddProductTaxController {}

class _FakeShop extends Fake with ChangeNotifier implements ShopController {
  @override
  ShopModel? get shopModel => null;
}

class _FakeCategory extends Fake with ChangeNotifier implements CategoryController {
  @override
  int? get categoryIndex => 1;
  @override
  int? get subCategoryIndex => 0;
  @override
  List<CategoryModel>? get categoryList => [CategoryModel(id: 10, name: 'Medical')];
}

void main() {
  test('Batch 24: Order constructor assigns id and orderStatus instead of self-assignment', () {
    final order = Order(id: 77, orderStatus: 'failed_to_deliver');
    expect(order.id, 77);
    expect(order.orderStatus, 'failed_to_deliver');
  });

  test('Batch 22/24: Product.taxIds constructor and RefundStatus.fromJson handle values safely', () {
    final product = Product(id: 9, taxIds: [1, 2]);
    expect(product.taxIds, [1, 2]);

    final statusFromInt = RefundStatus.fromJson({'change_by_id': 5, 'status': 'approved'});
    final statusFromString = RefundStatus.fromJson({'change_by_id': '6', 'status': 'rejected'});
    final statusFromBad = RefundStatus.fromJson({'change_by_id': 'bad', 'status': 'pending'});
    expect(statusFromInt.changeById, 5);
    expect(statusFromString.changeById, 6);
    expect(statusFromBad.changeById, isNull);
  });

  testWidgets('Batch 24: ShowOnMapDialogWidget renders fallback instead of throwing on empty coordinates',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ShowOnMapDialogWidget(
          billingAddressData: BillingAddressData(latitude: '', longitude: null),
        ),
      ),
    );
    expect(find.byIcon(Icons.location_off_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Batch 21/27: NotificationController releases loading on errors and drops stale pages', () async {
    final service = _FakeNotificationService();
    final controller = NotificationController(notificationServiceInterface: service);
    addTearDown(controller.dispose);

    // 1. Thrown exception on auction notifications releases loading cleanly.
    service.throwOnAuction = true;
    await controller.getAuctionNotificationList(1);
    expect(controller.isAuctionNotificationLoading, isFalse);

    // 2. Non-map markAuctionNotificationSeen does not crash.
    await controller.markAuctionNotificationSeen(id: 999);
    expect(controller.isAuctionNotificationLoading, isFalse);

    // 3. Stale notification page response cannot overwrite newer page.
    final older = controller.getNotificationList(1);
    final newer = controller.getNotificationList(1);
    service.listCalls[1].complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/n'),
      statusCode: 200,
      data: {'total_size': 2, 'offset': 1, 'notification': []},
    )));
    service.listCalls[0].complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/n'),
      statusCode: 200,
      data: {'total_size': 99, 'offset': 1, 'notification': []},
    )));
    await newer;
    await older;
    expect(controller.notificationModel?.totalSize, 2);
  });

  testWidgets(
      'Batch 22: AddProductSeoScreen blocks invalid submit without calling addProduct and accepts optional empty stock',
      (tester) async {
    const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (call) async => true);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, null));

    final service = _FakeProductService();
    final addCtrl = AddProductController(shopServiceInterface: service);
    final imgCtrl = AddProductImageController(shopServiceInterface: service);
    final varCtrl = VariationController(addProductServiceInterface: service);
    addTearDown(addCtrl.dispose);
    addTearDown(imgCtrl.dispose);
    addTearDown(varCtrl.dispose);

    addCtrl.titleControllerList.add(TextEditingController(text: ''));
    addCtrl.descriptionControllerList.add(TextEditingController(text: 'Good device'));
    addCtrl.productCode.text = '123456';
    addCtrl.noProductionExpiryDates = true;
    addCtrl.unitPriceController.text = '250';
    addCtrl.minimumOrderQuantityController.text = '1';
    addCtrl.shippingCostController.text = '0';
    varCtrl.attributeList!.add(AttributeModel(
      attribute: Attr(id: 0, name: 'Color'),
      active: false,
      controller: TextEditingController(),
      variants: [],
    ));
    varCtrl.totalQuantityController.text = '';
    imgCtrl.withoutColor.add(ImageModel(image: XFile('a.png'), type: 'product'));

    final navigatedTabs = <int>[];
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
          ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
          ChangeNotifierProvider<AiController>.value(value: _FakeAi()),
          ChangeNotifierProvider<AuthController>.value(value: _FakeAuth()),
          ChangeNotifierProvider<DigitalProductController>.value(value: _FakeDigital()),
          ChangeNotifierProvider<AddProductTaxController>.value(value: _FakeTax()),
          ChangeNotifierProvider<ShopController>.value(value: _FakeShop()),
          ChangeNotifierProvider<CategoryController>.value(value: _FakeCategory()),
          ChangeNotifierProvider<AddProductController>.value(value: addCtrl),
          ChangeNotifierProvider<AddProductImageController>.value(value: imgCtrl),
          ChangeNotifierProvider<VariationController>.value(value: varCtrl),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            _LabelsDelegate(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: AddProductSeoScreen(
            product: null,
            addProduct: null,
            unitPrice: '250',
            currentStock: '',
            minimumOrderQuantity: '1',
            categoryId: '10',
            onTabChanged: navigatedTabs.add,
          ),
        ),
      ),
    );
    await tester.pump();

    // 1. Empty title fails validation -> switches to tab 0 and NEVER calls addProduct.
    await tester.tap(find.byType(CustomButtonWidget).last);
    await tester.pump();
    expect(navigatedTabs, [0]);
    expect(service.addProductCalls, 0);

    // 2. Valid title + empty optional stock -> calls addProduct with 999999 without int.parse crash.
    addCtrl.titleControllerList.first.text = 'Medical Stethoscope';
    await tester.tap(find.byType(CustomButtonWidget).last);
    await tester.pump();
    expect(service.addProductCalls, 1);
    expect(service.lastSubmittedProduct?.currentStock, 999999);
    expect(service.lastSubmittedProduct?.minimumOrderQty, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
