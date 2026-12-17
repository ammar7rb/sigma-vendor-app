import 'dart:io';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_asset_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/helper/color_helper.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

class ColorVariationImageWidget extends StatefulWidget {
  final Product? product;
  const ColorVariationImageWidget({super.key, this.product});

  @override
  State<ColorVariationImageWidget> createState() => _ColorVariationImageWidgetState();
}

class _ColorVariationImageWidgetState extends State<ColorVariationImageWidget> {
  @override
  Widget build(BuildContext context) {
    bool isEditingProduct = widget.product != null;
    return Consumer<VariationController>(
      builder: (context, variationController, child) =>
          _buildVariationSection(context, variationController, isEditingProduct),
    );
  }

  Widget _buildVariationSection(BuildContext context, VariationController variationController, bool isEditingProduct) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          color: Theme.of(context).cardColor,
        ),
        padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              getTranslated('colour_wise_images', context)!,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color),
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: Dimensions.paddingSizeExtraSmall),

            _buildJpgPngLessThenMbRichText(context),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            if(variationController.attributeList![0].active && variationController.attributeList![0].variants.isNotEmpty)
              Consumer<AddProductImageController>(
                builder: (context, addProductImageController, child) =>
                    _buildImageGrid(context, addProductImageController, isEditingProduct),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageGrid(BuildContext context, AddProductImageController addProductImageController, bool isEditingProduct) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        childAspectRatio: 1,
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: addProductImageController.imagesWithColor.length,
      itemBuilder: (context, index) =>
          _buildColorImageItem(context, addProductImageController, index, isEditingProduct),
    );
  }

  Widget _buildColorImageItem(BuildContext context, AddProductImageController addProductImageController, int index, bool isEditingProduct) {
    String colorString = '0xff000000';
    final String? colorCode = addProductImageController.imagesWithColor[index].color;
    if(colorCode != null && colorCode.startsWith('#') && colorCode.length >= 7){
      colorString = '0xff${colorCode.substring(1, 7)}';
    }

    Brightness brightness = ThemeData.estimateBrightnessForColor(Color(int.parse(colorString)));
    Color iconColor = (brightness == Brightness.dark) ? Colors.white : Colors.black;

    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      child: addProductImageController.imagesWithColor[index].image == null ?
      _buildPlaceholderColorImage(context, isEditingProduct, addProductImageController, index, colorString, iconColor) :
      _buildPickedColorImage(context, addProductImageController, index, colorString, iconColor),
    );
  }

  Widget _buildPlaceholderColorImage(BuildContext context, bool isEditingProduct, AddProductImageController addProductImageController, int index, String colorString, Color iconColor) {
    final String? imagePath = addProductImageController.imagesWithColor[index].colorImage?.imageName?.path;
    return GestureDetector(
      onTap: () async {
        addProductImageController.pickImage(false, false, false, index, update: isEditingProduct);
      },
      child: Stack(children: [
        _buildPlaceholderImageDottedBorder(context, isEditingProduct, addProductImageController, index),

        if(imagePath == null || imagePath == '')
          _buildClickToAddPositioned(context),

        Positioned(left: 10, top: 10, child: _buildColorDot(colorString, iconColor)),

        if(imagePath != null && imagePath != '')
          _buildEditImageIconPositioned(addProductImageController, index),
      ]),
    );
  }

  Widget _buildPickedColorImage(BuildContext context, AddProductImageController addProductImageController, int index, String colorString, Color iconColor) {
    return Stack(children: [
      _buildAddProductImageControllerDottedBorder(context, addProductImageController, index),

      // Positioned(bottom: 0, right: 0, top: 0, left: 0,
      //   child: Align(alignment: Alignment.center,
      //     child: Icon(Icons.camera_alt, color: Colors.black.withValues(alpha:.5), size: 40))
      // ),

      Positioned(top: 10, left: 10,
        child: InkWell(
          splashColor: Colors.transparent,
          onTap: () {
            addProductImageController.pickImage(false, false, false, index);
          },
          child: _buildColorDot(colorString, iconColor),
        )
      ),

      _buildEditImageIconPositioned2(addProductImageController, index),
    ]);
  }

  Container _buildColorDot(String colorString, Color iconColor) {
    final color = Color(int.parse(colorString));
    return Container(width: 25, height: 25,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: ColorHelper.darken(color, 0.10), width: 1),
        borderRadius: BorderRadius.circular(20)),
      child: Padding(padding: const EdgeInsets.all(8.0),
        child: Image.asset(Images.edit, color: iconColor))
    );
  }

  RichText _buildJpgPngLessThenMbRichText(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style.copyWith(
          color: Theme.of(context).hintColor,
          fontSize: Dimensions.fontSizeSmall,
        ),
        children: <InlineSpan>[
          TextSpan(text: getTranslated('jpg_png_less_then_1_mb', context) ?? ''),
          TextSpan(
            text: getTranslated('ratio_1_1', context) ?? '',
            style: TextStyle(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall),
          ),
        ],
      ),
      textAlign: TextAlign.justify,
    );
  }

  DottedBorder _buildPlaceholderImageDottedBorder(BuildContext context, bool isEditingProduct, AddProductImageController addProductImageController, int index) {
    return DottedBorder(
      options: RoundedRectDottedBorderOptions (
        dashPattern: const [4,5],
        color: Theme.of(context).hintColor,
        radius: const Radius.circular(15),
      ),
      child:  ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        child: (isEditingProduct) ? (addProductImageController.imagesWithColor[index].colorImage?.imageName?.path != null && addProductImageController.imagesWithColor[index].colorImage?.imageName?.path != '') ?
        CustomImageWidget(
          placeholder: Images.placeholderImage,
          image: addProductImageController.imagesWithColor[index].colorImage?.imageName?.path ?? "",
          width: MediaQuery.of(context).size.width/2.3,
          height: MediaQuery.of(context).size.width/2.3,
          fit: BoxFit.cover
        ): SizedBox(
          width: MediaQuery.of(context).size.width/2.3,
          height: MediaQuery.of(context).size.width/2.3,
        ) : SizedBox(
          width: MediaQuery.of(context).size.width/2.3,
          height: MediaQuery.of(context).size.width/2.3,
        ),
      )
    );
  }

  Positioned _buildClickToAddPositioned(BuildContext context) {
    return Positioned(bottom: 0, right: 0, top: 0, left: 0,
      child: Align(
        alignment: Alignment.center,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CustomAssetImageWidget(Images.addImageIcon, height: 30, width: 30, color: Theme.of(context).hintColor.withValues(alpha: .7)),

          const SizedBox(height: Dimensions.paddingSizeSmall),
          Text(getTranslated('click_to_add', context)!, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.headlineMedium?.color))
        ]),

      ),
    );
  }

  Positioned _buildEditImageIconPositioned(AddProductImageController addProductImageController, int index) {
    return Positioned(right: 10, top: 10,
      child: SizedBox(width: 25, height: 25,
        child: InkWell(
          onTap: () {
            addProductImageController.pickImage(false, false, false, index);
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomAssetImageWidget(Images.editImageIcon, height: 25, width: 25),
            ],
          ),
        ),
      )
    );
  }

  DottedBorder _buildAddProductImageControllerDottedBorder(BuildContext context, AddProductImageController addProductImageController, int index) {
    return DottedBorder(
      options: RoundedRectDottedBorderOptions (
        dashPattern: const [4,5],
        color: Theme.of(context).hintColor,
        radius: const Radius.circular(15),
      ),
      child: Container(decoration: const BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),),
          child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
            child: Image.file(File(addProductImageController.imagesWithColor[index].image!.path),
              width: MediaQuery.of(context).size.width/2.3,
              height: MediaQuery.of(context).size.width/2.3,
              fit: BoxFit.cover)
          )
      )
    );
  }

  Positioned _buildEditImageIconPositioned2(AddProductImageController addProductImageController, int index) {
    return Positioned(right: 10, top: 10,
      child: SizedBox(width: 25, height: 25,
        child: InkWell(
          onTap: () {
            addProductImageController.pickImage(false, false, false, index);
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomAssetImageWidget(Images.editImageIcon, height: 25, width: 25),
            ],
          ),
        ),
      )
    );
  }
}
