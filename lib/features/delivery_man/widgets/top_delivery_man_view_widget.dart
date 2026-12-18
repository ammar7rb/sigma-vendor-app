import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/top_delivery_man.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/controllers/delivery_man_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/title_row_widget.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/screens/top_delivery_man_screen.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/widgets/top_delivery_man_widget.dart';



class TopDeliveryManViewWidget extends StatelessWidget {
  final bool isMain;
  const TopDeliveryManViewWidget({super.key, this.isMain = false});

  @override
  Widget build(BuildContext context) {
    return Consumer<DeliveryManController>(
      builder: (context, deliveryProvider, child) {
        return _buildBody(context, deliveryProvider);
      },
    );
  }

  Widget _buildBody(BuildContext context, DeliveryManController deliveryProvider) {
    final deliveryManList = deliveryProvider.topDeliveryManList;
    Widget listSection = const SizedBox.shrink();
    if (!deliveryProvider.isLoading) {
      if (deliveryManList != null && deliveryManList.isNotEmpty) {
        listSection = _buildGrid(context, deliveryManList);
      } else {
        listSection = Padding(
          padding: EdgeInsets.only(top: isMain ? 0.0 : MediaQuery.of(context).size.height / 3),
          child: const NoDataScreen(title: 'no_deliveryman_found'),
        );
      }
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      isMain ? _buildHeader(context, deliveryManList) : const SizedBox(),
      listSection,
      deliveryProvider.isLoading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(Dimensions.iconSizeExtraSmall),
                child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor)),
              ))
          : const SizedBox.shrink(),
    ]);
  }

  Widget _buildHeader(BuildContext context, List<DeliveryMan>? deliveryManList) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal : Dimensions.paddingSizeDefault,
          vertical: Dimensions.paddingSizeSmall),
      child: Row(
        children: [
          SizedBox(width: Dimensions.iconSizeDefault, child: Image.asset(Images.topDeliveryMan)),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
          Expanded(
            child: TitleRowWidget(title: '${getTranslated('top_delivery_man', context)}',
              onTap: (deliveryManList != null && deliveryManList.length > 4) ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopDeliveryMAnScreen())) : null),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, List<DeliveryMan> deliveryManList) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal : Dimensions.paddingSizeSmall,
          vertical: Dimensions.paddingSizeSmall),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 9,
          crossAxisSpacing: 5,
          childAspectRatio: MediaQuery.of(context).size.width < 400? 1/1.15 : MediaQuery.of(context).size.width < 415? 1/1.23: 1/1.35,
        ),
        padding: const EdgeInsets.all(0),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: isMain && deliveryManList.length > 4 ? 4: deliveryManList.length,
        itemBuilder: (context, index) {
          return ColoredBox(
            color: Colors.transparent,
            child: TopDeliveryManWidget(deliveryMan : deliveryManList[index]));
        },
      ),
    );
  }
}
