import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/cart_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/temporary_cart_for_customer_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/item_card_widget.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';

class _SplashServiceStub implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashControllerStub extends SplashController {
  _SplashControllerStub() : super(serviceInterface: _SplashServiceStub());

  @override
  ConfigModel get configModel =>
      ConfigModel(currencyModel: 'single_currency', decimalPointSettings: 2)
        ..currencySymbolPosition = 'left';

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _CartServiceStub implements CartServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TrackingCartController extends CartController {
  TemporaryCartListModel? model;
  int getTaxAmountCalls = 0;

  _TrackingCartController(this.model)
      : super(cartServiceInterface: _CartServiceStub());

  @override
  TemporaryCartListModel? get currentCartModel => model;

  @override
  void setQuantity(BuildContext context, bool isIncrement, int? index,
      {bool showToaster = false}) {
    final item = model!.cart![index!];
    item.quantity = (item.quantity ?? 1) + (isIncrement ? 1 : -1);
    notifyListeners();
  }

  @override
  Future<void> getTaxAmount() async {
    getTaxAmountCalls++;
  }
}

void main() {
  testWidgets(
      'disposing ItemCartWidget cancels pending debounce timer and prevents late getTaxAmount',
      (tester) async {
    final product = Product(
      id: 1,
      name: 'Syringe Box',
      unitPrice: 25.0,
      thumbnailFullUrl: ImageFullUrl(path: ''),
    );
    final cartItem = CartModel(
      25.0,
      0.0,
      1,
      0.0,
      null,
      null,
      null,
      null,
      product,
      'exclude',
    );
    final splash = _SplashControllerStub();
    final cart = _TrackingCartController(
      TemporaryCartListModel(cart: [cartItem]),
    );
    addTearDown(splash.dispose);
    addTearDown(cart.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<CartController>.value(value: cart),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: ItemCartWidget(
            cartModel: cartItem,
            index: 0,
            onChanged: () {},
          ),
        ),
      ),
    ));

    // Trigger the 500ms debounce timer on quantity increment.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Unmount ItemCartWidget before the 500ms debounce elapses.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(milliseconds: 600));

    // The cancelled debounce timer must not fire after widget disposal.
    expect(cart.getTaxAmountCalls, 0);
  });
}
