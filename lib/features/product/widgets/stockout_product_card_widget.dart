import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/filter_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/limited_stock_product_update_dialog.dart';
import 'package:sixvalley_vendor_app/features/restock/controllers/restock_controller.dart';
import 'package:sixvalley_vendor_app/helper/color_helper.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/confirmation_dialog_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/features/product_details/screens/product_details_screen.dart';



class StockOutProductWidget extends StatefulWidget {
  final Product productModel;
   const StockOutProductWidget({super.key, required this.productModel});

  @override
  State<StockOutProductWidget> createState() => _StockOutProductWidgetState();
}

class _StockOutProductWidgetState extends State<StockOutProductWidget> {
  @override
  void dispose() {
    _stockQuantityController.dispose();
    super.dispose();
  }

  final TextEditingController _stockQuantityController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final int variationLength = widget.productModel.variation?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeExtraSmall,
          0, Dimensions.paddingSizeExtraSmall,Dimensions.paddingSizeSmall,),
      child: Slidable(
        key: const ValueKey(0),

        startActionPane: _buildAreYouSureWantToDeleteThisProductActionPane(context),

        endActionPane: _buildEditActionPane(context),

        child: _buildCardContent(context, variationLength),
      ),
    );
  }

  Widget _buildCardContent(BuildContext context, int variationLength) {
    return Container(
      padding: const EdgeInsets.only(left : Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.grey[Provider.of<ThemeController>(context).darkTheme ? 800 : 200]!, spreadRadius: 0.5, blurRadius: 0.3)],),
      child: Stack(children: [
          GestureDetector(
            onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> ProductDetailsScreen(productModel: widget.productModel))),
            child: _buildProductRow(context, variationLength),
          ),


          _buildConsumer(),
        ],
      ),
    );
  }

  Widget _buildProductRow(BuildContext context, int variationLength) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)),
      child: Row(mainAxisAlignment: MainAxisAlignment.start,crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildProductModelPadding(context),
          const SizedBox(width: Dimensions.paddingSizeSmall,),


          Flexible(child: Padding(padding: const EdgeInsets.all(8.0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.productModel.name ?? '', style: robotoRegular.copyWith(color: ColorHelper.blendColors(Colors.white, Theme.of(context).textTheme.bodyLarge!.color!, 0.7)),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              _buildStockOutRow(context),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              variationLength != 0?
              Text('$variationLength ${getTranslated('variation', context)}'):const SizedBox(),
            ],),
          ),
          ),
        ],),
    );
  }

  ActionPane _buildAreYouSureWantToDeleteThisProductActionPane(BuildContext context) {
    return ActionPane(
      motion: const ScrollMotion(),
      dragDismissible: false,
      dismissible: DismissiblePane(onDismissed: () {
        ConfirmationDialogWidget(icon: Images.deleteProduct,
            refund: false,
            description: getTranslated('are_you_sure_want_to_delete_this_product', context),
            onYesPressed: () {
              Provider.of<ProductController>(context, listen:false).deleteProduct(context ,widget.productModel.id).then((value) {
                Provider.of<ProductController>(Get.context!, listen: false).getStockOutProductList(1, 'en');
                Provider.of<ProductController>(Get.context!, listen: false).getSellerProductList(Provider.of<ProfileController>(Get.context!, listen: false).
                userInfoModel!.id.toString(), 1, 'en','',
                  filterSearchModel:  FilterModel(
                  reload: true
                ),
                );
              });
            }
        );
      }),
      children:  [
        _buildAreYouSureWantToDeleteThisProductSlidableAction2(context),
        SlidableAction(
          onPressed: (value){
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddProductTabView(product: widget.productModel, fromHome: false)));
          },
          backgroundColor: Theme.of(context).primaryColor.withValues(alpha:.05),
          foregroundColor: Theme.of(context).primaryColor,
          icon: Icons.edit,
          label: getTranslated('edit', context),
        ),
      ],
    );
  }

  SlidableAction _buildAreYouSureWantToDeleteThisProductSlidableAction2(BuildContext context) {
    return SlidableAction(
      onPressed: (value){
        showDialog(context: context, builder: (BuildContext context){
          return ConfirmationDialogWidget(icon: Images.deleteProduct,
              refund: false,
              description: getTranslated('are_you_sure_want_to_delete_this_product', context),
              onYesPressed: () {
                Provider.of<ProductController>(context, listen:false).deleteProduct(context ,widget.productModel.id).then((value) {
                  Provider.of<ProductController>(Get.context!, listen: false).getStockOutProductList(1, 'en');
                  Provider.of<ProductController>(Get.context!, listen: false).getSellerProductList(Provider.of<ProfileController>(Get.context!, listen: false).
                  userInfoModel!.id.toString(), 1, 'en','',
                    filterSearchModel:  FilterModel(
                    reload: true
                  ),
                  );
                });
              }
          );});
      },
      backgroundColor: Theme.of(context).colorScheme.error.withValues(alpha:.05),
      foregroundColor: Theme.of(context).colorScheme.error,
      icon: Icons.delete_forever_rounded,
      label: getTranslated('delete', context),
    );
  }

  ActionPane _buildEditActionPane(BuildContext context) {
    return ActionPane(
      motion: const ScrollMotion(),
      children: [
        _buildAreYouSureWantToDeleteThisProductSlidableAction(context),
        SlidableAction(
          onPressed: (value){
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddProductTabView(product: widget.productModel, fromHome: false,)));
          },
          backgroundColor: Theme.of(context).primaryColor.withValues(alpha:.05),
          foregroundColor: Theme.of(context).primaryColor,
          icon: Icons.edit,
          label: getTranslated('edit', context),
        ),
      ],
    );
  }

  SlidableAction _buildAreYouSureWantToDeleteThisProductSlidableAction(BuildContext context) {
    return SlidableAction(
      onPressed: (value){
        showDialog(context: context, builder: (BuildContext context){
          return ConfirmationDialogWidget(icon: Images.deleteProduct,
            refund: false,
            description: getTranslated('are_you_sure_want_to_delete_this_product', context),
            onYesPressed: () {
              Provider.of<ProductController>(context, listen:false).deleteProduct(context ,widget.productModel.id).then((value) {
                Provider.of<ProductController>(Get.context!, listen: false).getStockOutProductList(1, 'en');
                Provider.of<ProductController>(Get.context!, listen: false).getSellerProductList(Provider.of<ProfileController>(Get.context!, listen: false).
                userInfoModel!.id.toString(), 1, 'en','',
                  filterSearchModel:  FilterModel(
                  reload: true
                ),
                );
              });
            }
          );
        });
      },
      backgroundColor: Theme.of(context).colorScheme.error.withValues(alpha:.05),
      foregroundColor: Theme.of(context).colorScheme.error,
      icon: Icons.delete_forever_rounded,
      label: getTranslated('delete', context),
    );
  }

  Padding _buildProductModelPadding(BuildContext context) {
    return Padding(padding: EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall,
          right: Provider.of<LocalizationController>(context, listen: false).isLtr? 0: Dimensions.fontSizeSmall),

      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withValues(alpha:.10),
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),),
        width: Dimensions.stockOutImageSize,
        height: Dimensions.stockOutImageSize,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
            child: CustomImageWidget(image: '${widget.productModel.thumbnailFullUrl?.path}')
        ),
      ),
    );
  }

  Row _buildStockOutRow(BuildContext context) {
    return Row(children: [

        Container(padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeExtraSmall,
              Dimensions.paddingSizeVeryTiny, Dimensions.paddingSizeExtraSmall,
              Dimensions.paddingSizeVeryTiny),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
            color :widget.productModel.currentStock == 0?
            Theme.of(context).colorScheme.error:
            Theme.of(context).colorScheme.onSecondary),


          child:widget.productModel.currentStock == 0?
          Text('${widget.productModel.currentStock.toString()} ${getTranslated('stock_out', context)}'
              , style: robotoRegular.copyWith(color: Colors.white),
              maxLines: 1, overflow: TextOverflow.ellipsis):
          Text('${widget.productModel.currentStock.toString()} ${getTranslated('in_stock', context)}'
              , style: robotoRegular.copyWith(color: Colors.white),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Consumer<RestockController> _buildConsumer() {
    return Consumer<RestockController>(
        builder: (context, productProvider, _) {
          return Positioned(bottom: 13, right: Provider.of<LocalizationController>(context, listen: false).isLtr? 15 : null,
            left: Provider.of<LocalizationController>(context, listen: false).isLtr? null : 5,
            child: Container(height: 35, width: 35,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha:.75),
              borderRadius: BorderRadius.circular(20),),
            child: Center(child:  _buildProductVariationsInkWell(context, productProvider),
            ),
          ),);
        }
    );
  }

  InkWell _buildProductVariationsInkWell(BuildContext context, RestockController productProvider) {
    return InkWell(
    onTap: (){
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return LimitedStockQuantityUpdateDialogWidget(
              stockQuantityController: _stockQuantityController,
              product: widget.productModel,
              title: getTranslated('product_variations', context),
              onYesPressed: () {
                bool isEmpty = false;

                if(productProvider.variationQuantityController.isNotEmpty){
                  for (int i=0; i< productProvider.variationQuantityController.length; i++) {
                    if(productProvider.variationQuantityController[i].text == '' && !isEmpty) {
                      isEmpty = true;
                    }
                  }
                }

                if(isEmpty) {
                  showCustomSnackBarWidget(getTranslated('variation_quantity_is_required', context), sanckBarType: SnackBarType.error, context);
                } else if(_stockQuantityController.text.toString().isEmpty){
                  showCustomSnackBarWidget(getTranslated('product_quantity_is_required', context), context);
                  if (kDebugMode) {
                    print(widget.productModel.id);
                  }
                }else{
                  productProvider.updateProductQuantity(context, widget.productModel.id, int.parse(_stockQuantityController.text.toString()), widget.productModel.variation!);
                }
              }
          );
        },
      );
    },
    child: const Center(child: Icon(Icons.add, color: Colors.white)));
  }
}
