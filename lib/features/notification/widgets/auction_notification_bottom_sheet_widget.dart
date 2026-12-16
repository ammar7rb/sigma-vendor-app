import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_asset_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_details_screen.dart';
import 'package:sixvalley_vendor_app/features/notification/domain/models/auction_notification_model.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

class AuctionNotificationBottomSheetWidget extends StatelessWidget {
  final AuctionNotificationItem item;

  const AuctionNotificationBottomSheetWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _buildMessageColumn(context),
    );
  }

  Column _buildMessageColumn(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Container(
          width: 40,
          height: 5,
          decoration: BoxDecoration(
            color: Theme.of(context).hintColor.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        _buildGavelIconContainer(context),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        _buildTypeLabelPadding(context),

        if (item.message != null && item.message!.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _buildMessagePadding(context),
        ],

        if (item.auctionProductName != null) ...[
          const SizedBox(height: Dimensions.paddingSizeDefault),
          _buildCustomImageWidgetContainer(context),
        ],

        const SizedBox(height: Dimensions.paddingSizeDefault),

        _buildViewDetailsGestureDetector(context),

        const SizedBox(height: Dimensions.paddingSizeLarge),
      ],
    );
  }

  Container _buildGavelIconContainer(BuildContext context) {
    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
        border: Border.all(
          color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          width: 2,
        ),
      ),
      child: Center(
        child: CustomAssetImageWidget(
          Images.gavelIcon,
          width: 36,
          height: 36,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }

  Padding _buildTypeLabelPadding(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
      child: Text(
        item.typeLabel,
        textAlign: TextAlign.center,
        style: titilliumBold.copyWith(
          fontSize: Dimensions.fontSizeLarge,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        ),
      ),
    );
  }

  Padding _buildMessagePadding(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
      child: Text(
        item.message!,
        textAlign: TextAlign.center,
        style: titilliumRegular.copyWith(
          fontSize: Dimensions.fontSizeDefault,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }

  Container _buildCustomImageWidgetContainer(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).hintColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: CustomImageWidget(
              image: item.auctionProductThumbnailFullUrl ?? '',
              width: 45,
              height: 45,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            child: Text(
              item.auctionProductName!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titilliumRegular.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: Dimensions.fontSizeDefault,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  GestureDetector _buildViewDetailsGestureDetector(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AuctionDetailsScreen(fromNotification: false, auctionId: item.auctionProductId ?? 0)),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.paddingSizeDefault,
          vertical: Dimensions.paddingSizeSmall,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        ),
        child: Text(
          getTranslated('view_details', context) ?? 'View Details',
          style: titilliumBold.copyWith(
            fontSize: Dimensions.fontSizeDefault,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
