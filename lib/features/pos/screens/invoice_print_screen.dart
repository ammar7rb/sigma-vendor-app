import 'dart:async';
import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/invoice_model.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/invoice_dialog_widget.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';


class InVoicePrintScreen extends StatefulWidget {
  final InvoiceModel? invoice;
  final ShopModel? shopModel;
  final int? orderId;
  final double? discountProduct;
  final double? couponDiscountProduct;
  final double? extraDiscountAmount;
  final double? tax;
  final double? total;
  final double? subTotal;
  const InVoicePrintScreen({super.key, this.invoice, this.shopModel, this.orderId, this.discountProduct, this.total, this.couponDiscountProduct, this.tax, this.extraDiscountAmount, this.subTotal});

  @override
  State<InVoicePrintScreen> createState() => _InVoicePrintScreenState();
}

class _InVoicePrintScreenState extends State<InVoicePrintScreen> {
  final splashProvider = Provider.of<SplashController>(Get.context!, listen: false);

  bool connected = false;
  List<BluetoothInfo>? availableBluetoothDevices;
  bool _isLoading = false;
  final List<int> _paperSizeList = [80, 58];
  int _selectedSize = 80;
  ScreenshotController screenshotController = ScreenshotController();
  String? _warningMessage;
  bool _printLoading = false;

  bool _connecting = false;

  Future<void> getBluetooth() async {
    if (_isLoading || _connecting) return;
    setState(() => _isLoading = true);
    try {
      final devices = await PrintBluetoothThermal.pairedBluetooths;
      if (!mounted) return;
      final online = await PrintBluetoothThermal.connectionStatus;
      if (!mounted) return;
      availableBluetoothDevices = devices;
      connected = online;
      _warningMessage = devices.isEmpty
          ? getTranslated('no_thermal_printer_connected', context)
          : null;
      if (!online) context.read<CartController>().setBluetoothMacAddress('');
    } catch (error) {
      _failure(error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> setConnect(String mac) async {
    if (_connecting || _isLoading || _printLoading || mac.isEmpty) return;
    _connecting = true;
    try {
      final result = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      if (!mounted) return;
      if (!result) {
        _warning('no_thermal_printer_connected');
        return;
      }
      context.read<CartController>().setBluetoothMacAddress(mac);
      setState(() => connected = true);
    } catch (error) {
      _failure(error);
    } finally {
      _connecting = false;
    }
  }

  void _failure(Object error) {
    debugPrint('Printer operation failed (${error.runtimeType})');
    if (mounted) _warning('failed_title');
  }

  void _warning(String key) {
    showCustomSnackBarWidget(getTranslated(key, context)!, context,
        sanckBarType: SnackBarType.warning);
  }

  @override
  void initState() {
    super.initState();
    getBluetooth();
  }

  Future<void> _printReceipt() async {
    if (_printLoading) return;
    if (_connecting || _isLoading) return;
    setState(() => _printLoading = true);
    try {
      final online = await PrintBluetoothThermal.connectionStatus;
      if (!mounted) return;
      if (!online) {
        _warning('no_thermal_printer_connected');
        return;
      }
      final image = await screenshotController.capture(delay: const Duration(milliseconds: 10));
      if (!mounted) return;
      if (image == null) throw StateError('Receipt capture failed');
      final ticket = await testTicket(image);
      if (!mounted) return;
      if (!await PrintBluetoothThermal.writeBytes(ticket)) {
        throw StateError('Printer did not accept receipt');
      }
    } catch (error) {
      _failure(error);
    } finally {
      if (mounted) setState(() => _printLoading = false);
    }
  }

  Future<List<int>> testTicket(Uint8List screenshot) async {
    List<int> bytes = [];
    final img.Image? image = img.decodeImage(screenshot);
    if (image == null) throw const FormatException('Invalid receipt image');
    img.Image resized = img.copyResize(image, width: _selectedSize == 80 ? 500 : 365);
    final profile = await CapabilityProfile.load();
    final generator = Generator(_selectedSize == 80 ? PaperSize.mm80 : PaperSize.mm58, profile);

    // Using `ESC *`
    bytes += generator.image(resized);

    bytes += generator.feed(2);
    bytes += generator.cut();
    return bytes;
  }

  @override
  Widget build(BuildContext context) {

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Text(getTranslated('paired_bluetooth',  Get.context!,)!, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),
                const SizedBox(width: Dimensions.paddingSizeSmall),

                SizedBox(height: 20, width: 20,
                  child: _isLoading ?  CircularProgressIndicator(
                    color: Theme.of(context).primaryColor,
                  ) : InkWell(
                    onTap: () => getBluetooth(),
                    child: Icon(Icons.refresh, color: Theme.of(context).primaryColor),
                  ),
                ),
              ]),

              SizedBox(width: 100, child: DropdownButton<int>(
                hint: Text(getTranslated('select',  Get.context!)!),
                value: _selectedSize,
                items: _paperSizeList.map((int? value) {
                  return DropdownMenuItem<int>(
                      value: value,
                      child: Text('$value''mm'));
                }).toList(),
                onChanged: (int? value) {
                  setState(() {
                    _selectedSize = value!;
                  });
                },
                isExpanded: true, underline: const SizedBox(),
              )),

            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            child: Column(children: [
              availableBluetoothDevices != null && (availableBluetoothDevices?.length ?? 0) > 0 ? ListView.builder(
                itemCount: availableBluetoothDevices?.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return Consumer<CartController>(
                      builder:(context, cartController, child){
                      bool isConnected = connected &&  availableBluetoothDevices![index].macAdress == cartController.getBluetoothMacAddress();

                      return Stack(children: [

                        ListTile(
                          selected: isConnected,
                          onTap: () {
                            if(availableBluetoothDevices?[index].macAdress.isNotEmpty ?? false) {
                              setConnect(availableBluetoothDevices?[index].macAdress ?? '');
                            }
                          },
                          title: Text(availableBluetoothDevices?[index].name ?? ''),
                          subtitle: Text(
                            isConnected ? getTranslated('connected',  Get.context!)! :  getTranslated('click_to_connect',  Get.context!)!,
                            style: robotoRegular.copyWith(color: isConnected ? null : Theme.of(context).primaryColor),
                          ),
                        ),

                        if(availableBluetoothDevices?[index].macAdress == cartController.getBluetoothMacAddress())
                          Positioned.fill(
                            child: Align(alignment: Provider.of<LocalizationController>(Get.context!, listen: false).isLtr ? Alignment.centerRight : Alignment.centerLeft, child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: Dimensions.paddingSizeExtraSmall,
                                horizontal: Dimensions.paddingSizeLarge,
                              ),
                              child: Icon(Icons.check_circle_outline_outlined, color: Theme.of(context).primaryColor,),
                            )),
                          ),
                        ],
                      );
                    }
                );
              }) : Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                child: Text(
                  _warningMessage?? '',
                  style: robotoRegular.copyWith(color: Colors.redAccent),
                ),
              ),

              InvoiceDialogWidget(
                shopModel: widget.shopModel, orderId: widget.orderId, invoice: widget.invoice,
                discountProduct: widget.discountProduct, total: widget.total, couponDiscountProduct: widget.couponDiscountProduct,
                extraDiscountAmount: widget.extraDiscountAmount,
                tax: widget.tax, screenshotController: screenshotController,
                subTotal: widget.subTotal,
              ),
            ]),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: CustomButtonWidget(
            btnTxt: _printLoading ? getTranslated('printing',  Get.context!)! : getTranslated('print_invoice',  Get.context!)!,
            onTap: _printLoading ? null : _printReceipt,
          ),
        ),

      ],
    );
  }
}