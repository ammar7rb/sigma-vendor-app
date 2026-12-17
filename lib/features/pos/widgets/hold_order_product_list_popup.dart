import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/cart_model.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

class HoldOrderProductListPopup extends StatelessWidget {
  final List<CartModel>? cart;
  const HoldOrderProductListPopup({super.key, this.cart});

  @override
  Widget build(BuildContext context) {
    return Dialog( surfaceTintColor: Theme.of(context).cardColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _buildProductListContainer(context),
        _buildCartItemList(context),
      ]),
    );
  }

  Widget _buildCartItemList(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cart!.length,
        itemBuilder: (context, index) => _buildCartItemRow(context, index),
        separatorBuilder: (BuildContext context, int index) {
          return Divider(color: Theme.of(context).hintColor.withValues(alpha:0.50));
        },
      ),
    );
  }

  Widget _buildCartItemRow(BuildContext context, int index) {
    final CartModel item = cart![index];
    double productPrice = Provider.of<CartController>(context, listen: false).calculateProductPrice(item);
    String varientKey = _resolveVariantKey(item);

    return SizedBox(
      height: 90,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildItemThumbnail(item),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          _buildItemDetails(context, item, varientKey),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          _buildPadding(index, context),
          _buildProductPricePadding(context, productPrice),
        ]),
      ),
    );
  }

  String _resolveVariantKey(CartModel item) {
    if(item.variant != null && item.variant != '') {
      return item.variant ?? '';
    } else if (item.varientKey != null && item.varientKey != '') {
      return item.varientKey ?? '';
    }
    return '';
  }

  Widget _buildItemThumbnail(CartModel item) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: CustomImageWidget(
        image: '${item.product?.thumbnailFullUrl?.path}',
        width: Dimensions.imageSize,
        height: Dimensions.imageSize,
      ),
    );
  }

  Widget _buildItemDetails(BuildContext context, CartModel item, String varientKey) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.product?.name ?? '',
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Text('1 ${item.product!.unit ?? ''}',
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
        Text(varientKey,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
      ]),
    );
  }

  Padding _buildPadding(int index, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      child: Text( 'x' '${cart![index].quantity}',
        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).hintColor),
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Padding _buildProductPricePadding(BuildContext context, double productPrice) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      child: Text(PriceConverter.convertPrice(context, productPrice),
        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Container _buildProductListContainer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).hintColor.withValues(alpha:0.15),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(Dimensions.radiusDefault),
          topLeft: Radius.circular(Dimensions.radiusDefault),
        ),
      ),
      child: Row(mainAxisAlignment : MainAxisAlignment.center, children: [
        Text('${getTranslated('product_list', context)}',
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
        ),
        ],
      )
    );
  }
}
