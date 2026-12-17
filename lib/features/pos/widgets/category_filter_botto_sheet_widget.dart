import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';

class CategoryFilterBottomSheetWidget extends StatelessWidget {
  const CategoryFilterBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryController>(
      builder: (context, categoryProvider, _) =>
          _buildSheetContainer(context, categoryProvider),
    );
  }

  Widget _buildSheetContainer(
      BuildContext context, CategoryController categoryProvider) {
    List<CategoryModel>? categoryList = categoryProvider.categoryList;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: const EdgeInsets.only(top: Dimensions.paddingSizeDefault, bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(Dimensions.paddingSizeSmall),
          topRight: Radius.circular(Dimensions.paddingSizeSmall),
        )
      ),
      child: (categoryList != null && categoryList.isNotEmpty && categoryProvider.selectedCategory.isNotEmpty)
          ? _buildCategoryContent(context, categoryProvider, categoryList)
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildCategoryContent(BuildContext context,
      CategoryController categoryProvider, List<CategoryModel> categoryList) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCategoryWiseFilterRow(context),
        _buildCategoryList(categoryProvider, categoryList),
        _buildSearchButton(context, categoryProvider, categoryList),
      ],
    );
  }

  Widget _buildCategoryList(
      CategoryController categoryProvider, List<CategoryModel> categoryList) {
    return Flexible(
      child: SingleChildScrollView(
        child: Column(
          children: [
            ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: categoryList.length,
              itemBuilder: (context, index){
                return Row(children: [
                  Checkbox(value: categoryProvider.selectedCategory[index],
                    onChanged: (onChanged){
                      categoryProvider.setSelectedCategoryForFilter(index, onChanged);
                    }),
                  Text(categoryList[index].name!, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
                ],);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchButton(BuildContext context,
      CategoryController categoryProvider, List<CategoryModel> categoryList) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
      child: Consumer<ProductController>(
        builder: (context, productProvider, _) {
          return CustomButtonWidget(
            btnTxt: getTranslated('search', context),
            onTap: () => _onSearchTap(context, categoryProvider, categoryList),
          );
        }
      ),
    );
  }

  void _onSearchTap(BuildContext context,
      CategoryController categoryProvider, List<CategoryModel> categoryList) {
    List<String> ids = [];
    if(categoryProvider.selectedCategory.isNotEmpty){
      for(int i=0; i< categoryProvider.selectedCategory.length; i++){
        if(categoryProvider.selectedCategory[i]!){
          ids.add(categoryList[i].id.toString());
        }
      }
      Navigator.pop(context);
      Provider.of<ProductController>(context, listen: false).getPosProductList(1, context, ids);
    }else{
      showCustomSnackBarWidget(getTranslated('please_select_a_category_to_filter', context), context, isToaster: true);
    }
  }

  Row _buildCategoryWiseFilterRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 1,
          child: SizedBox()),

        Expanded(
          flex: 2,
          child: Text(getTranslated('category_wise_filter', context)!, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color))
        ),


        Expanded(
          flex: 1,
          child: _buildResetConsumer()
        ),
      ],
    );
  }

  Consumer<ProductController> _buildResetConsumer() {
    return Consumer<ProductController>(
      builder: (context, productProvider, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if(productProvider.isFilterApplied)
            InkWell(
              onTap: () {
                Navigator.pop(context);
                productProvider.isFilterReset(false);
                productProvider.getPosProductList(1, context, []);
                Provider.of<CategoryController>(context,listen: false).getCategoryList(context, null, 'en');
              },
              child: Row(children: [
                SizedBox(width: 20, child: Image.asset(Images.reset)),
                Text('${getTranslated('reset', context)}', style: robotoRegular.copyWith(color: Theme.of(context).primaryColor)),
                const SizedBox(width: Dimensions.paddingSizeDefault,)
              ]),
            ),

          ],
        );
      }
    );
  }
}
