import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_details_model.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/edit_auction_address_screen.dart';

import 'auction_test_support.dart';

AuctionAddressInfo _address({
  String? name = 'Buyer Name',
  String? phone = '01012345678',
  String? email = 'buyer@example.com',
  String? city = 'Cairo',
  String? zip = '12345',
  String? country = 'Egypt',
  String? address = 'Main St',
}) =>
    AuctionAddressInfo(
      contactPersonName: name,
      phone: phone,
      email: email,
      city: city,
      zip: zip,
      country: country,
      address: address,
    );

Future<void> _openScreen(
  WidgetTester tester,
  AuctionHost host, {
  AuctionAddressInfo? currentAddress,
  String addressType = 'shipping',
  int auctionProductId = 42,
  bool wrapNavigator = true,
}) async {
  if (!wrapNavigator) {
    await host.pump(
      tester,
      EditAuctionAddressScreen(
        auctionProductId: auctionProductId,
        addressType: addressType,
        currentAddress: currentAddress,
      ),
    );
    await tester.pump();
    return;
  }
  await host.pump(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.push<bool>(
              context,
              MaterialPageRoute<bool>(
                builder: (_) => EditAuctionAddressScreen(
                  auctionProductId: auctionProductId,
                  addressType: addressType,
                  currentAddress: currentAddress,
                ),
              ),
            ),
            child: const Text('open-edit-address'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open-edit-address'));
  await tester.pumpAndSettle();
}

List<CustomTextFieldWidget> _fields(WidgetTester tester) =>
    tester.widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget))
        .toList();

void main() {
  testWidgets('prefills address fields from currentAddress', (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await _openScreen(tester, host, currentAddress: _address());

    final fields = _fields(tester);
    expect(fields.length, 7);
    expect(fields.map((f) => f.controller?.text).toList(), [
      'Buyer Name',
      '01012345678',
      'buyer@example.com',
      'Cairo',
      '12345',
      'Egypt',
      'Main St',
    ]);
    expect(find.text('update_address'), findsWidgets);
  });

  testWidgets('leaves fields empty when currentAddress is null',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await _openScreen(tester, host);
    final fields = _fields(tester);
    expect(fields.every((f) => (f.controller?.text ?? '').isEmpty), isTrue);
  });

  testWidgets('trims field values and submits updateAuctionAddress payload',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.addressCompleter = Completer<ApiResponse>();
    await _openScreen(tester, host, currentAddress: _address(), addressType: 'billing', auctionProductId: 77);

    final controllers = _fields(tester).map((f) => f.controller!).toList();
    controllers[0].text = '  New Name  ';
    controllers[1].text = '  01099999999 ';
    controllers[2].text = '  new@example.com  ';
    controllers[3].text = '  Giza  ';
    controllers[4].text = ' 54321 ';
    controllers[5].text = '  EG  ';
    controllers[6].text = '  12 Street  ';
    await tester.pump();

    expect(find.byType(CustomButtonWidget), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(host.auctionController.isAddressUpdating, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(CustomButtonWidget), findsNothing);
    expect(host.auctionService.addressCalls.single, {
      'auctionProductId': 77,
      'addressType': 'billing',
      'contactPersonName': 'New Name',
      'phone': '01099999999',
      'city': 'Giza',
      'zip': '54321',
      'email': 'new@example.com',
      'address': '12 Street',
      'country': 'EG',
    });

    host.auctionService.addressCompleter!.complete(ApiResponse.withError('failed'));
    await tester.pump();
    await tester.pump();
    expect(host.auctionController.isAddressUpdating, isFalse);
    expect(find.byType(EditAuctionAddressScreen), findsOneWidget);
    expect(find.byType(CustomButtonWidget), findsOneWidget);
  });

  testWidgets('successful update shows snackbar and pops with true',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.addressResponse = ok({'status': 200});
    await _openScreen(tester, host, currentAddress: _address());

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pumpAndSettle();

    expect(find.byType(EditAuctionAddressScreen), findsNothing);
    expect(find.text('address_updated_successfully'), findsOneWidget);
    expect(host.auctionService.addressCalls.single['auctionProductId'], 42);
    expect(host.auctionService.addressCalls.single['addressType'], 'shipping');
    expect(host.auctionService.addressCalls.single['contactPersonName'],
        'Buyer Name');
  });
}
