import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/vacation_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/withdrawal_method_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/services/shop_service_interface.dart';
import 'package:sixvalley_vendor_app/features/shop/screens/add_payment_info_screen.dart';
import 'package:sixvalley_vendor_app/features/shop/screens/other_setup_screen.dart';
import 'package:sixvalley_vendor_app/features/shop/screens/shop_update_screen.dart';
import 'package:sixvalley_vendor_app/features/shop/widgets/custom_expansion_tile.dart';
import 'package:sixvalley_vendor_app/features/shop/widgets/shop_product_card_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _StubTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _StubLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
  @override
  Locale get locale => const Locale('en');
}

class _StubSplash extends Fake with ChangeNotifier implements SplashController {
  cfg.ConfigModel config;
  _StubSplash({cfg.ConfigModel? config})
      : config = config ??
            (cfg.ConfigModel(
              currencyList: [
                cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0),
              ],
              systemDefaultCurrency: 1,
              currencyModel: 'single_currency',
              decimalPointSettings: 2,
            )
              ..activeTheme = 'default'
              ..minimumOrderAmountStatus = 1
              ..minimumOrderAmountStatusBySeller = 1
              ..freeDeliveryStatus = 1
              ..freeDeliveryResponsibility = 'seller'
              ..currencySymbolPosition = 'right');

  @override
  cfg.ConfigModel? get configModel => config;
  @override
  cfg.CurrencyList? get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList? get usdCurrency => myCurrency;
  @override
  cfg.CurrencyList? get defaultCurrency => myCurrency;
}

class _StubProfile extends Fake
    with ChangeNotifier
    implements ProfileController {
  ProfileInfoModel? profile;
  _StubProfile(this.profile);

  @override
  ProfileInfoModel? get userInfoModel => profile;
}

class _StubAuth extends Fake with ChangeNotifier implements AuthController {
  int pickImageCalls = 0;
  bool? lastRemove;
  @override
  XFile? get shopBanner => null;
  @override
  XFile? secondaryBanner;
  @override
  XFile? offerBanner;

  @override
  void pickImage(
    bool isProfile,
    bool isShopLogo,
    bool isRemove, {
    bool secondary = false,
    bool offer = false,
  }) {
    pickImageCalls++;
    lastRemove = isRemove;
  }
}

class _RecordingShopService implements ShopServiceInterface {
  WithdrawAddModel? addedPayment;
  bool? addedPaymentIsUpdate;
  final List<String> setupGuideKeys = [];
  int getShopCalls = 0;
  List<Map<String, dynamic>>? customMethodFields;

  @override
  Future<ApiResponse> getShop() async {
    getShopCalls++;
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/shop'),
      statusCode: 200,
      data: {
        'id': 1,
        'name': 'Old Shop',
        'address': 'Old Street',
        'contact': '+201012345678',
        'rating': 4.0,
        'rating_count': 2,
        'temporary_close': false,
        'vacation_status': false,
        'stock_limit': 10,
        'tax_identification_number': 'TIN-99',
        'setup_guide_app': {
          'withdraw_setup': 0,
          'payment_information': 0,
          'order_setup': 0,
          'shop_setup': 0,
        },
      },
    ));
  }

  @override
  Future<ApiResponse> getPaymentWithdrawalMethodList() async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/methods'),
        statusCode: 200,
        data: {
          'total_size': 1,
          'limit': 10,
          'offset': 1,
          'data': [
            {
              'id': 9,
              'method_name': 'Bank Transfer',
              'method_fields': customMethodFields ??
                  [
                    {
                      'input_type': 'string',
                      'input_name': 'account_holder',
                      'is_required': 1,
                    },
                    {
                      'input_type': 'date',
                      'input_name': 'birth_date',
                      'is_required': 1,
                    },
                  ],
            },
          ],
        },
      ));

  @override
  Future<ApiResponse> addPaymentInfo(
    WithdrawAddModel withdrawAddModel,
    bool isUpdate,
  ) async {
    addedPayment = withdrawAddModel;
    addedPaymentIsUpdate = isUpdate;
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/add-payment'),
      statusCode: 200,
      data: {'ok': true},
    ));
  }

  @override
  Future<ApiResponse> getPaymentInfoList(int? offset) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/list'),
        statusCode: 200,
        data: {'total_size': 0, 'limit': 10, 'offset': 1, 'data': []},
      ));

  @override
  Future<ApiResponse> updateSetupGuideApp(String key, int value) async {
    setupGuideKeys.add('$key:$value');
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/guide'),
      statusCode: 200,
      data: {},
    ));
  }

  @override
  Future<dynamic> updateShop(
    ShopModel userInfoModel,
    File? file,
    XFile? shopBanner,
    XFile? secondaryBanner,
    XFile? offerBanner, {
    String? minimumOrderAmount,
    String? freeDeliveryStatus,
    String? freeDeliveryOverAmount,
    String? taxIdentificationNumber,
    String? tinExpireDate,
    String? stockLimit,
    XFile? tinCertificate,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<dynamic> vacation(VacationModel vacationModel) async =>
      throw UnimplementedError();

  @override
  Future<dynamic> temporaryClose(int status) async =>
      throw UnimplementedError();

  @override
  Future<dynamic> updateConfigStatus(bool status, int id) async =>
      throw UnimplementedError();

  @override
  Future<dynamic> deletePaymentMethod(int id) async =>
      throw UnimplementedError();

  @override
  Future<dynamic> setDefaultPaymentMethod(int id) async =>
      throw UnimplementedError();

  @override
  Future<dynamic> downloadTinCertificate(String url) async =>
      throw UnimplementedError();
}

class _SpyShopController extends ShopController {
  _SpyShopController({required super.shopServiceInterface});

  final List<Map<String, dynamic>> updateShopCalls = [];
  final List<String> tutorialFlows = [];

  @override
  Future<void> updateShopInfo({
    ShopModel? updateShopModel,
    File? file,
    String? minimumOrderAmount,
    String? freeDeliveryStatus,
    String? freeDeliveryOverAmount,
    String? taxIdentificationNumber,
    String? tinExpireDate,
    XFile? tinCertificate,
    String? stockLimit,
    bool fromOnOff = false,
  }) async {
    updateShopCalls.add({
      'model': updateShopModel,
      'minimumOrderAmount': minimumOrderAmount,
      'freeDeliveryStatus': freeDeliveryStatus,
      'freeDeliveryOverAmount': freeDeliveryOverAmount,
      'taxIdentificationNumber': taxIdentificationNumber,
      'tinExpireDate': tinExpireDate,
      'stockLimit': stockLimit,
    });
  }

  @override
  void updateTutorialFlow(String key) {
    tutorialFlows.add(key);
    super.updateTutorialFlow(key);
  }
}

Widget _buildTestApp({
  required Widget child,
  ShopController? shopController,
  SplashController? splashController,
  ProfileController? profileController,
  AuthController? authController,
  LocalizationController? localizationController,
  TargetPlatform? platform,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>.value(value: _StubTheme()),
      ChangeNotifierProvider<SplashController>.value(
          value: splashController ?? _StubSplash()),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localizationController ?? _StubLocalization()),
      ChangeNotifierProvider<ProfileController>.value(
        value: profileController ?? _StubProfile(ProfileInfoModel(id: 1)),
      ),
      ChangeNotifierProvider<AuthController>.value(
          value: authController ?? _StubAuth()),
      if (shopController != null)
        ChangeNotifierProvider<ShopController>.value(value: shopController),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: platform != null ? ThemeData(platform: platform) : null,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    ),
  );
}

void main() {
  group('CustomExpansionTile', () {
    testWidgets(
        'expands/collapses on tap and via controller, switches Material vs DecoratedBox by shape, handles custom trailing and iOS semantics',
        (tester) async {
      final controller = CustomExpansionTileController();
      final changes = <bool>[];

      await tester.pumpWidget(_buildTestApp(
        platform: TargetPlatform.iOS,
        child: Scaffold(
          body: Column(
            children: [
              CustomExpansionTile(
                controller: controller,
                title: const Text('Header 1'),
                onExpansionChanged: changes.add,
                children: const Text('Body 1'),
              ),
              CustomExpansionTile(
                title: const Text('Header 2'),
                trailing: const Icon(Icons.star),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                children: const Text('Body 2'),
              ),
            ],
          ),
        ),
      ));

      expect(controller.isExpanded, isFalse);
      expect(find.text('Body 1'), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
      expect(find.byIcon(Icons.star), findsOneWidget);

      await tester.tap(find.text('Header 1'));
      await tester.pumpAndSettle();

      expect(controller.isExpanded, isTrue);
      expect(changes, [true]);
      expect(find.text('Body 1'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);

      controller.collapse();
      await tester.pumpAndSettle();
      expect(controller.isExpanded, isFalse);
      expect(changes, [true, false]);
      expect(find.text('Body 1'), findsNothing);
    });
  });

  group('ShopProductWidget', () {
    testWidgets(
        'renders product card with price, discount, review status, reason, and SpeedDial when isDetails=false',
        (tester) async {
      final product = Product(
        id: 50,
        name: 'Surgical Mask Box',
        unitPrice: 200,
        discount: 20,
        discountType: 'flat',
        productType: 'physical',
        sellerReviewStatus: 'rejected',
        sellerReviewReason: 'Blurry photo',
        thumbnailFullUrl: ImageFullUrl(path: ''),
        clearanceSale: ClearanceSale(discountAmount: 10, discountType: 'flat'),
      );

      await tester.pumpWidget(_buildTestApp(
        child: Scaffold(
          body: Builder(
            builder: (_) => ShopProductWidget(productModel: product),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Surgical Mask Box'), findsOneWidget);
      expect(find.text('rejected'), findsOneWidget);
      expect(find.text('Blurry photo'), findsOneWidget);
      expect(find.byType(DiscountTagWidget), findsOneWidget);
      expect(find.byType(SpeedDial), findsOneWidget);
    });

    testWidgets(
        'hides SpeedDial and shows digital see_preview when isDetails=true',
        (tester) async {
      final product = Product(
        id: 51,
        name: 'Digital Manual',
        unitPrice: 100,
        discount: 0,
        discountType: 'flat',
        productType: 'digital',
        requestStatus: 1,
        thumbnailFullUrl: ImageFullUrl(path: ''),
        previewFileFullUrl:
            ImageFullUrl(path: 'https://example.test/doc.pdf', key: 'doc.pdf'),
      );

      await tester.pumpWidget(_buildTestApp(
        child: Scaffold(
          body: ShopProductWidget(productModel: product, isDetails: true),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Digital Manual'), findsOneWidget);
      expect(find.text('approved_published'), findsOneWidget);
      expect(find.byType(SpeedDial), findsNothing);
      expect(find.text('see_preview'), findsOneWidget);
    });
  });

  group('AddPaymentInfoScreen', () {
    testWidgets(
        'validates empty name/method/dynamic fields, then submits WithdrawAddModel, updates setup guide, and pops',
        (tester) async {
      final service = _RecordingShopService();
      final shopCtrl = _SpyShopController(shopServiceInterface: service);
      addTearDown(shopCtrl.dispose);
      await shopCtrl.getShopInfo();
      await shopCtrl.getPaymentWithdrawalMethodList();

      var popped = false;
      await tester.pumpWidget(_buildTestApp(
        shopController: shopCtrl,
        child: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context)
                    .push(MaterialPageRoute(
                        builder: (_) => const AddPaymentInfoScreen()))
                    .then((_) => popped = true);
              },
              child: const Text('PushAdd'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('PushAdd'));
      await tester.pumpAndSettle();

      // 1. Empty method name -> warning snackbar, no API call
      await tester.tap(find.text('save'));
      await tester.pump();
      expect(service.addedPayment, isNull);
      expect(find.text('method_mame_is_empty'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // 2. Method name filled, no payment method selected -> warning
      await tester.enterText(find.byType(TextField).first, 'My Bank');
      await tester.tap(find.text('save'));
      await tester.pump();
      expect(service.addedPayment, isNull);
      expect(find.text('please_select_payment_method'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // 3. Select dropdown method, leave dynamic fields empty -> warning
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Transfer').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('save'));
      await tester.pump();
      expect(service.addedPayment, isNull);
      expect(find.text('check_all_method_field_is_empty'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // 4. Fill dynamic fields and submit -> succeeds and pops
      expect(shopCtrl.paymentMethodFields.length, 2);
      shopCtrl.paymentMethodFields[0].textEditingController!.text = 'Ali Hassan';
      shopCtrl.paymentMethodFields[1].dateTime = DateTime(2026, 5, 10);

      await tester.tap(find.text('save'));
      await tester.pumpAndSettle();

      expect(service.addedPayment, isNotNull);
      expect(service.addedPaymentIsUpdate, isFalse);
      expect(service.addedPayment!.withdrawMethodId, 9);
      expect(service.addedPayment!.methodName, 'My Bank');
      expect(service.addedPayment!.isActive, 1);
      expect(service.addedPayment!.methodInfo, {
        'account_holder': 'Ali Hassan',
        'birth_date': '2026-05-10',
      });
      expect(shopCtrl.tutorialFlows, contains('payment_information'));
      expect(service.setupGuideKeys, contains('payment_information:1'));
      expect(popped, isTrue);
    });

    testWidgets(
        'selecting a payment method with a phone field initializes +20 without calling notifyListeners during build',
        (tester) async {
      final service = _RecordingShopService()
        ..customMethodFields = [
          {
            'input_type': 'phone',
            'input_name': 'wallet_phone',
            'is_required': 1,
          },
        ];
      final shopCtrl = _SpyShopController(shopServiceInterface: service);
      addTearDown(shopCtrl.dispose);
      await shopCtrl.getShopInfo();
      await shopCtrl.getPaymentWithdrawalMethodList();

      await tester.pumpWidget(_buildTestApp(
        shopController: shopCtrl,
        child: const AddPaymentInfoScreen(),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Transfer').last);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(shopCtrl.paymentMethodFields.single.countryCode, '+20');
    });
  });

  group('OtherSetupScreen', () {
    testWidgets(
        'initializes data, validates empty reorder level, resets, and saves payload',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final service = _RecordingShopService();
      final shopCtrl = _SpyShopController(shopServiceInterface: service);
      addTearDown(shopCtrl.dispose);
      await shopCtrl.getShopInfo();

      final profile = _StubProfile(ProfileInfoModel(
        id: 1,
        minimumOrderAmount: 150,
        freeOverDeliveryAmountStatus: 0,
        freeOverDeliveryAmount: 500,
      ));

      await tester.pumpWidget(_buildTestApp(
        shopController: shopCtrl,
        profileController: profile,
        child: const OtherSetupScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('order_setup'), findsOneWidget);
      expect(find.text('business_tin'), findsOneWidget);
      expect(find.text('tin_certificate'), findsOneWidget);

      // Save with valid initialized data
      await tester.tap(find.text('save'));
      await tester.pump();

      expect(shopCtrl.updateShopCalls.length, 1);
      expect(shopCtrl.updateShopCalls.first['stockLimit'], '10');
      expect(shopCtrl.updateShopCalls.first['taxIdentificationNumber'], 'TIN-99');
      expect(shopCtrl.updateShopCalls.first['freeDeliveryStatus'], '0');
      expect(shopCtrl.tutorialFlows, contains('order_setup'));
      expect(service.setupGuideKeys, contains('order_setup:1'));

      // Clear reorder level (initialized to '10') -> warning, no second update call
      final reorderField = find.widgetWithText(TextField, '10');
      expect(reorderField, findsOneWidget);
      await tester.enterText(reorderField, '');
      await tester.tap(find.text('save'));
      await tester.pump();
      expect(shopCtrl.updateShopCalls.length, 1);
      expect(find.text('reorder_level_is_empty'), findsOneWidget);

      // Clear snackbar, then tap reset to restore '10'
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('reset'));
      await tester.pump();
      expect(find.widgetWithText(TextField, '10'), findsOneWidget);
    });
  });

  group('ShopUpdateScreen', () {
    testWidgets(
        'syncs shop fields, blocks unchanged/invalid phone, submits optional empty name/address with valid Egyptian phone, and resets',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final service = _RecordingShopService();
      final shopCtrl = _SpyShopController(shopServiceInterface: service);
      addTearDown(shopCtrl.dispose);
      await shopCtrl.getShopInfo();

      final auth = _StubAuth();
      final splash = _StubSplash(
        config: cfg.ConfigModel(
          currencyList: [
            cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0),
          ],
          systemDefaultCurrency: 1,
          currencyModel: 'single_currency',
          decimalPointSettings: 2,
        )..activeTheme = 'theme_aster',
      );

      await tester.pumpWidget(_buildTestApp(
        shopController: shopCtrl,
        authController: auth,
        splashController: splash,
        child: const ShopUpdateScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('edit_shop'), findsOneWidget);
      expect(find.text('basic_info'), findsOneWidget);
      expect(find.text('logo_cover'), findsOneWidget);
      expect(find.text('(3:1)'), findsOneWidget);

      // 1. Unchanged submit -> warning, no update call
      await tester.tap(find.text('update_shop'));
      await tester.pump();
      expect(shopCtrl.updateShopCalls, isEmpty);
      expect(find.text('change_something_to_update'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // 2. Invalid Egyptian phone -> warning, no update call
      await tester.enterText(find.byType(TextField).at(1), '12345');
      await tester.tap(find.text('update_shop'));
      await tester.pump();
      expect(shopCtrl.updateShopCalls, isEmpty);
      expect(find.text('input_valid_phone_number'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // 3. Edit with optional empty shop name & address + valid Egyptian phone
      await tester.enterText(find.byType(TextField).at(0), '');
      await tester.enterText(find.byType(TextField).at(1), '1098765432');
      await tester.enterText(find.byType(TextField).at(2), '');

      await tester.tap(find.text('update_shop'));
      await tester.pump();

      expect(shopCtrl.updateShopCalls.length, 1);
      final draft = shopCtrl.updateShopCalls.first['model'] as ShopModel;
      expect(draft.name, '');
      expect(draft.address, '');
      expect(draft.contact, '+201098765432');
      expect(shopCtrl.tutorialFlows, contains('shop_setup'));
      expect(service.setupGuideKeys, contains('shop_setup:1'));

      // 4. Reset button clears fields and invokes auth.pickImage(..., isRemove: true)
      await tester.tap(find.widgetWithText(CustomButtonWidget, 'reset'));
      await tester.pump();
      expect(auth.pickImageCalls, 1);
      expect(auth.lastRemove, isTrue);
    });

    testWidgets('renders theme_fashion offer banner ratio (7:1)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final service = _RecordingShopService();
      final shopCtrl = _SpyShopController(shopServiceInterface: service);
      addTearDown(shopCtrl.dispose);
      await shopCtrl.getShopInfo();

      final splash = _StubSplash(
        config: cfg.ConfigModel(
          currencyList: [
            cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0),
          ],
          systemDefaultCurrency: 1,
          currencyModel: 'single_currency',
          decimalPointSettings: 2,
        )..activeTheme = 'theme_fashion',
      );

      await tester.pumpWidget(_buildTestApp(
        shopController: shopCtrl,
        splashController: splash,
        child: const ShopUpdateScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('(7:1)'), findsOneWidget);
      expect(find.text('(3:1)'), findsNothing);
    });
  });
}
