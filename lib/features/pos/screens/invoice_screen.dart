import 'package:sixvalley_vendor_app/features/pos/domain/models/invoice_model.dart' show InvoiceModel;
import 'package:flutter/foundation.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/invoice_element_widget.dart';
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_divider_widget.dart';
import 'invoice_print_screen.dart';



class InVoiceScreen extends StatefulWidget {
  final int? orderId;
  const InVoiceScreen({super.key, this.orderId});

  @override
  State<InVoiceScreen> createState() => _InVoiceScreenState();
}

class _InVoiceScreenState extends State<InVoiceScreen> {
  Future<void> _loadData() async {
    await context.read<CartController>().getInvoiceData(widget.orderId);
    if (mounted) context.read<ShopController>().getShopInfo();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: getTranslated('invoice', context),),

      body: Consumer<ShopController>(
        builder: (context, shopController, _) {
          return SingleChildScrollView(
            child: Consumer<CartController>(
              builder: (context, cartController, _) => _buildInvoiceBody(
                  context, shopController, cartController),
            ),
          );
        }
      ),
    );
  }

  Widget _buildInvoiceBody(BuildContext context, ShopController shopController,
      CartController cartController) {
    final invoice = cartController.invoice;
    if (invoice == null) {
      return Center(child: cartController.isLoading
          ? const CircularProgressIndicator()
          : Text(getTranslated('no_data_found', context)!));
    }
    final amounts = _calculateInvoiceAmounts(context, cartController, invoice);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          const Expanded(flex: 3,child: SizedBox.shrink()),
          _buildPrintButton(context, shopController, cartController, invoice, amounts),
        ],),
      ),

      _buildPhoneColumn(shopController, context),


      Consumer<CartController>(
        builder: (context, cartController, _) => _buildInvoiceDetails(
            context, invoice, cartController, amounts),
      ),
    ]);
  }

  ({double subTotal, double extraDiscountAmount, double totalPayableAmount})
      _calculateInvoiceAmounts(BuildContext context,
          CartController cartController, InvoiceModel invoice) {
    final subTotal = invoice.details!.fold<double>(0, (sum, line) =>
        sum + cartController.calculateInvoiceProductPrice(line));
    final extraDiscountAmount = double.parse(
        PriceConverter.discountCalculationWithOutSymbol(context,
            subTotal - (invoice.discountAmount ?? 0) - cartController.discountOnProduct,
            invoice.extraDiscount ?? 0, invoice.extraDiscountType));
    final totalPayableAmount = double.parse(
        PriceConverter.convertPriceWithoutSymbol(context, invoice.orderAmount));
    return (subTotal: subTotal, extraDiscountAmount: extraDiscountAmount,
        totalPayableAmount: totalPayableAmount);
  }

  Padding _buildPrintButton(BuildContext context, ShopController shopController,
      CartController cartController, InvoiceModel invoice,
      ({double subTotal, double extraDiscountAmount, double totalPayableAmount}) amounts) {
    return Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      child: Container(width: 80,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
          color: Theme.of(context).primaryColor,
        ),

        child: InkWell(
          onTap: () {
            _allowPermission().then((access) {
              if (!context.mounted || !identical(cartController.invoice, invoice)) return;
              if (!access) {
                showCustomSnackBarWidget(getTranslated('no_thermal_printer_connected', context)!,
                    context, sanckBarType: SnackBarType.warning);
              } else {
                _showPrintDialog(context, shopController, cartController, invoice, amounts);
              }
            });

          },
          child: Center(child: _buildPrintRow(context)),
        ),),
    );
  }

  void _showPrintDialog(BuildContext context, ShopController shopController,
      CartController cartController, InvoiceModel invoice,
      ({double subTotal, double extraDiscountAmount, double totalPayableAmount}) amounts) {
    showDialog(context: context, builder: (BuildContext context){
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
        insetPadding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: InVoicePrintScreen(
          shopModel: shopController.shopModel,
          invoice : invoice,
          orderId: widget.orderId,
          discountProduct: cartController.discountOnProduct,
          couponDiscountProduct: cartController.invoice?.discountAmount ?? 0,
          extraDiscountAmount: amounts.extraDiscountAmount,
          tax: (cartController.invoice?.totalTaxAmount ?? 0),
          total: amounts.totalPayableAmount,
          subTotal: amounts.subTotal,
        ),
      );
    });
  }

  Widget _buildInvoiceDetails(BuildContext context, InvoiceModel invoice,
      CartController cartController,
      ({double subTotal, double extraDiscountAmount, double totalPayableAmount}) amounts) {
    return cartController.invoice != null && cartController.invoice!.details != null &&  cartController.invoice!.details!.isNotEmpty ?
      Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: _buildInvoiceDetailsColumn(context, invoice, cartController, amounts),
      ) : const SizedBox();
  }

  Column _buildInvoiceDetailsColumn(BuildContext context, InvoiceModel invoice,
      CartController cartController,
      ({double subTotal, double extraDiscountAmount, double totalPayableAmount}) amounts) {
    return Column(children: [
      ..._buildInvoiceHeaderRows(context, invoice, cartController),
      ..._buildInvoiceSummaryRows(context, invoice, cartController, amounts),
    ]);
  }

  List<Widget> _buildInvoiceHeaderRows(BuildContext context, InvoiceModel invoice,
      CartController cartController) {
    return [
      CustomDividerWidget(color: Theme.of(context).hintColor),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      _buildInvoiceRow(context),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      _buildPaidByRow(invoice, context, cartController),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      CustomDividerWidget(color: Theme.of(context).hintColor),
      const SizedBox(height: Dimensions.paddingSizeLarge),


      _buildProductInfoInvoiceElementViewWidget(context),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      _buildCartControllerListView(cartController, context),
    ];
  }

  List<Widget> _buildInvoiceSummaryRows(BuildContext context, InvoiceModel invoice,
      CartController cartController,
      ({double subTotal, double extraDiscountAmount, double totalPayableAmount}) amounts) {
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
        child: CustomDividerWidget(color: Theme.of(context).hintColor),
      ),


      _buildSubtotalColumn(context, amounts.subTotal, cartController, amounts.extraDiscountAmount),

      Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
        child: CustomDividerWidget(color: Theme.of(context).hintColor),
      ),

      _buildTotalRow(context, amounts.totalPayableAmount),
      const SizedBox(height: Dimensions.paddingSizeDefault),


      _buildPaidAmountRow(context, cartController),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

      if(cartController.invoice!.paidAmount != null)
      _buildChangeAmountRow(context, invoice),


      const SizedBox(height: Dimensions.paddingSizeDefault),

      Text('"""${getTranslated('thank_you', context)}"""', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),

      Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeLarge),
        child: CustomDividerWidget(color: Theme.of(context).hintColor),
      ),
    ];
  }

  Row _buildTotalRow(BuildContext context, double totalPayableAmount) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
      Text(getTranslated('total', context)!,style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color),),
      Text(PriceConverter.getUnitCurrency(context, totalPayableAmount),
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),
    ]);
  }

  Row _buildPaidAmountRow(BuildContext context, CartController cartController) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
      Text(getTranslated('paid_amount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
      Text(PriceConverter.convertPrice(context,  cartController.invoice!.paidAmount ?? 0), style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
    ]);
  }

  Row _buildPrintRow(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.event_note_outlined, color: Theme.of(context).cardColor, size: 15,),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Text(getTranslated('print', context)!, style: robotoRegular.copyWith(color: Theme.of(context).cardColor),),
      ],
    );
  }

  Row _buildInvoiceRow(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text('${getTranslated('invoice', context)!.toUpperCase()} # ${widget.orderId}',
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color )),

      Text(getTranslated('payment_method', context)!,
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),
    ],);
  }

  Row _buildPaidByRow(InvoiceModel invoice, BuildContext context, CartController cartController) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(invoice.createdAt == null ? '' : DateConverter.dateTimeStringToMonthAndTime(invoice.createdAt!),
          style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),

        Text('${getTranslated('paid_by', context)} ${getTranslated(cartController.invoice!.paymentMethod??'cash', context)}',
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color
      )),
    ],);
  }

  InvoiceElementViewWidget _buildProductInfoInvoiceElementViewWidget(BuildContext context) {
    return InvoiceElementViewWidget(
      serial: getTranslated('sl', context),
      title: getTranslated('product_info', context),
      quantity: getTranslated('qty', context),
      price: getTranslated('price', context), isBold: true
    );
  }

  ListView _buildCartControllerListView(CartController cartController, BuildContext context) {
    return ListView.builder(
      itemBuilder: (con, index){
        return _buildNoDataFoundSizedBox(index, cartController, context);
      },
      itemCount: cartController.invoice!.details!.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
    );
  }

  Column _buildSubtotalColumn(BuildContext context, double subTotal, CartController cartController, double extraDiscountAmount) {
    return Column(children: [

      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
        Text(getTranslated('subtotal', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
        Text(PriceConverter.convertPrice(context, subTotal),  style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
      ],),
      const SizedBox(height: Dimensions.paddingSizeSmall),


      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
        Text(getTranslated('product_discount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
        Text('- ${PriceConverter.convertPrice(context, cartController.discountOnProduct)}', style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
      ],),
      const SizedBox(height: Dimensions.paddingSizeSmall),


      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
        Text(getTranslated('coupon_discount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
        Text('- ${PriceConverter.convertPrice(context, cartController.invoice!.discountAmount ?? 0)}', style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
      ],),
      const SizedBox(height: Dimensions.paddingSizeSmall),


      _buildExtraDiscountRow(context, extraDiscountAmount),
      const SizedBox(height: Dimensions.paddingSizeSmall),


      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
        Text(getTranslated('tax', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
        Text(' ${PriceConverter.convertPrice(context, cartController.invoice?.totalTaxAmount ?? 0)}', style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
      ]),
      const SizedBox(height: Dimensions.paddingSizeSmall),
    ],);
  }

  Row _buildExtraDiscountRow(BuildContext context, double extraDiscountAmount) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
      Text(getTranslated('extra_discount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
      Text(' - '
        '${PriceConverter.getUnitCurrency(context, extraDiscountAmount)}',
        style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)
      ),
    ],);
  }

  Row _buildChangeAmountRow(BuildContext context, InvoiceModel invoice) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
      Text(getTranslated('change_amount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),

      Text(
        PriceConverter.convertPrice(context, invoice.change),
        style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)
      ),
    ]);
  }

  Column _buildPhoneColumn(ShopController shopController, BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.center, children: [

      Padding(
        padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Text(shopController.shopModel?.name??'',
          style: robotoBold.copyWith(
            fontSize: Dimensions.fontSizeExtraLargeTwenty,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          maxLines: 2, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),


      Text('${getTranslated('phone', context)} : ${shopController.shopModel?.contact??''}',
        style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

    ],);
  }

  SizedBox _buildNoDataFoundSizedBox(int index, CartController cartController, BuildContext context) {
    return SizedBox(height: 55,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(children: [
          Expanded(flex: 5,
            child:  Row(mainAxisAlignment: MainAxisAlignment.start,children: [
              Text((index+1).toString()),
              const SizedBox(width: Dimensions.paddingSizeDefault),

              cartController.invoice!.details![index].variant != null ?
              Expanded(
                child: Text('${cartController.invoice!.details![index].productDetails?.name ?? getTranslated('no_data_found', context)} (${cartController.invoice!.details![index].variant??''})',
                  maxLines: 2,overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color))) :
              Expanded(
                child: Text('${cartController.invoice!.details![index].productDetails?.name ?? getTranslated('no_data_found', context)}',
                  maxLines: 2,overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)))

            ],)
          ),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          Expanded(flex: 3,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Text(cartController.invoice!.details![index].qty.toString(), style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),

              const SizedBox(width: Dimensions.paddingSizeDefault),
              Text(PriceConverter.convertPrice(context,
                cartController.calculateInvoiceProductPrice(cartController.invoice!.details![index])),
                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)
              ),
            ],),
          ),
        ])
      ),
    );
  }
}


Future<bool> _allowPermission() async {
  if (kIsWeb) return false;
  if (await PrintBluetoothThermal.isPermissionBluetoothGranted) return true;
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  // The installed plugin checks BLUETOOTH_CONNECT only on Android 12+.
  final status = await Permission.bluetoothConnect.request();
  return status.isGranted && await PrintBluetoothThermal.isPermissionBluetoothGranted;
}
