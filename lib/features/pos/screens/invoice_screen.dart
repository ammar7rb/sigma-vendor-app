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
              builder: (context, cartController, _) {

                final invoice = cartController.invoice;
                if (invoice == null) {
                  return Center(child: cartController.isLoading
                      ? const CircularProgressIndicator()
                      : Text(getTranslated('no_data_found', context)!));
                }
                final subTotal = invoice.details!.fold<double>(0, (sum, line) =>
                    sum + cartController.calculateInvoiceProductPrice(line));
                final extraDiscountAmount = double.parse(
                    PriceConverter.discountCalculationWithOutSymbol(context,
                        subTotal - (invoice.discountAmount ?? 0) - cartController.discountOnProduct,
                        invoice.extraDiscount ?? 0, invoice.extraDiscountType));
                final totalPayableAmount = double.parse(
                    PriceConverter.convertPriceWithoutSymbol(context, invoice.orderAmount));

                return Column(children: [

                  Padding(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                    child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      const Expanded(flex: 3,child: SizedBox.shrink()),
                      Padding(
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
                                        extraDiscountAmount: extraDiscountAmount,
                                        tax: (cartController.invoice?.totalTaxAmount ?? 0),
                                        total: totalPayableAmount,
                                        subTotal: subTotal,
                                      ),
                                    );
                                  });
                                }
                              });

                            },
                            child: Center(child: Row(
                              children: [
                                Icon(Icons.event_note_outlined, color: Theme.of(context).cardColor, size: 15,),
                                const SizedBox(width: Dimensions.paddingSizeSmall),
                                Text(getTranslated('print', context)!, style: robotoRegular.copyWith(color: Theme.of(context).cardColor),),
                              ],
                            )),
                          ),),
                      ),

                    ],),
                  ),

                  Column(crossAxisAlignment: CrossAxisAlignment.center, children: [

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

                  ],),


                  Consumer<CartController>(
                    builder: (context, cartController, _) {
                      return cartController.invoice != null && cartController.invoice!.details != null &&  cartController.invoice!.details!.isNotEmpty ?
                        Padding(
                        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                        child: Column(children: [
                          CustomDividerWidget(color: Theme.of(context).hintColor),
                          const SizedBox(height: Dimensions.paddingSizeDefault),

                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text('${getTranslated('invoice', context)!.toUpperCase()} # ${widget.orderId}',
                                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color )),

                            Text(getTranslated('payment_method', context)!,
                                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),
                          ],),
                          const SizedBox(height: Dimensions.paddingSizeSmall),

                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(invoice.createdAt == null ? '' : DateConverter.dateTimeStringToMonthAndTime(invoice.createdAt!),
                                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),

                              Text('${getTranslated('paid_by', context)} ${getTranslated(cartController.invoice!.paymentMethod??'cash', context)}',
                                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color
                            )),
                          ],),
                          const SizedBox(height: Dimensions.paddingSizeDefault),

                          CustomDividerWidget(color: Theme.of(context).hintColor),
                          const SizedBox(height: Dimensions.paddingSizeLarge),


                          InvoiceElementViewWidget(
                            serial: getTranslated('sl', context),
                            title: getTranslated('product_info', context),
                            quantity: getTranslated('qty', context),
                            price: getTranslated('price', context), isBold: true
                          ),
                          const SizedBox(height: Dimensions.paddingSizeDefault),

                          ListView.builder(
                            itemBuilder: (con, index){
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
                            },
                            itemCount: cartController.invoice!.details!.length,
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
                            child: CustomDividerWidget(color: Theme.of(context).hintColor),
                          ),


                          Column(children: [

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
                              Text('- ${PriceConverter.convertPrice(context, cartController.invoice!.discountAmount)}', style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
                            ],),
                            const SizedBox(height: Dimensions.paddingSizeSmall),


                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                              Text(getTranslated('extra_discount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
                              Text(' - '
                                '${PriceConverter.getUnitCurrency(context, extraDiscountAmount)}',
                                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)
                              ),
                            ],),
                            const SizedBox(height: Dimensions.paddingSizeSmall),


                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                              Text(getTranslated('tax', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
                              Text(' ${PriceConverter.convertPrice(context, cartController.invoice?.totalTaxAmount)}', style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
                            ]),
                            const SizedBox(height: Dimensions.paddingSizeSmall),
                          ],),

                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
                            child: CustomDividerWidget(color: Theme.of(context).hintColor),
                          ),

                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                            Text(getTranslated('total', context)!,style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color),),
                            Text(PriceConverter.getUnitCurrency(context, totalPayableAmount),
                                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),
                          ]),
                          const SizedBox(height: Dimensions.paddingSizeDefault),


                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                            Text(getTranslated('paid_amount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),),
                            Text(PriceConverter.convertPrice(context,  cartController.invoice!.paidAmount), style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
                          ]),
                          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                          if(cartController.invoice!.paidAmount != null)
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                            Text(getTranslated('change_amount', context)!,style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),

                            Text(
                              PriceConverter.convertPrice(context, invoice.change),
                              style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)
                            ),
                          ]),


                          const SizedBox(height: Dimensions.paddingSizeDefault),

                          Text('"""${getTranslated('thank_you', context)}"""', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Theme.of(context).textTheme.bodyLarge?.color)),

                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeLarge),
                            child: CustomDividerWidget(color: Theme.of(context).hintColor),
                          ),
                        ]),
                      ) : const SizedBox();
                    }
                  ),
                ]);

              }
            ),
          );
        }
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
