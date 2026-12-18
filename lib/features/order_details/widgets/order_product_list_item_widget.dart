import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/helper/image_size_checker.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';

import '../../../main.dart';

class OrderedProductListItemWidget extends StatefulWidget {
  final OrderDetailsModel? orderDetailsModel;
  final String? paymentStatus;
  final OrderModel? orderModel;
  final int? orderId;
  final int? index;
  final int? length;
  const OrderedProductListItemWidget(
      {super.key,
      this.orderDetailsModel,
      this.paymentStatus,
      this.orderModel,
      this.orderId,
      this.index,
      this.length});

  @override
  State<OrderedProductListItemWidget> createState() =>
      _OrderedProductListItemWidgetState();
}

class _OrderedProductListItemWidgetState
    extends State<OrderedProductListItemWidget> {
  final ReceivePort _port = ReceivePort();
  StreamSubscription<dynamic>? _portSubscription;

  @override
  void initState() {
    super.initState();

    IsolateNameServer.registerPortWithName(
        _port.sendPort, 'downloader_send_port');
    _portSubscription = _port.listen((dynamic data) {
      if (mounted) setState(() {});
    });

    FlutterDownloader.registerCallback(downloadCallback);
  }

  @override
  void dispose() {
    _portSubscription?.cancel();
    _port.close();
    if (IsolateNameServer.lookupPortByName('downloader_send_port') ==
        _port.sendPort) {
      IsolateNameServer.removePortNameMapping('downloader_send_port');
    }
    super.dispose();
  }

  static void downloadCallback(String id, int status, int progress) {
    final SendPort? send =
        IsolateNameServer.lookupPortByName('downloader_send_port');
    send?.send([id, status, progress]);
  }

  PlatformFile? fileNamed;
  File? file;
  int? fileSize;

  @override
  Widget build(BuildContext context) {
    final model = widget.orderDetailsModel!;
    final digitalVariation = _findDigitalVariation(model);
    final variation = _findVariation(model);
    if (model.productDetails == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraSmall),
      child: Container(
        decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
            border: Border.all(
                width: .5,
                color: Theme.of(context)
                    .primaryColor
                    .withValues(alpha: .125))),
        padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeSmall,
            vertical: Dimensions.paddingSizeSmall),
        child: Column(
          children: [
            _buildMainRow(context, model, digitalVariation, variation),
            _buildOrderDetailsModelSizedBox2(),
            _buildDigitalSection(context),
          ],
        ),
      ),
    );
  }

  DigitalVariation? _findDigitalVariation(OrderDetailsModel model) {
    final details = model.productDetails;
    if (details == null ||
        model.variant == null ||
        model.variant!.isEmpty ||
        model.productDetails?.productType != 'digital') {
      return null;
    }
    DigitalVariation? found;
    for (final dv in details.digitalVariation ?? []) {
      if (dv.variantKey == model.variant) found = dv;
    }
    return found;
  }

  Variation? _findVariation(OrderDetailsModel model) {
    final details = model.productDetails;
    if (details == null ||
        model.productDetails?.productType != 'physical' ||
        model.productDetails?.variation == null ||
        details.variation!.isEmpty) {
      return null;
    }
    Variation? found;
    for (final v in details.variation ?? []) {
      if (v.type == model.variant) found = v;
    }
    return found;
  }

  double _currentPrice(OrderDetailsModel model,
      DigitalVariation? digitalVariation, Variation? variation) {
    final details = model.productDetails!;
    if (model.variant != null &&
        model.variant!.isNotEmpty &&
        details.productType == 'digital' &&
        digitalVariation != null) {
      return double.parse(digitalVariation.price!.toString());
    }
    if (details.productType == 'physical' &&
        details.variation != null &&
        details.variation!.isNotEmpty) {
      return variation?.price ?? 0;
    }
    return details.unitPrice!.toDouble();
  }

  // Padding(padding: const EdgeInsets.symmetric(vertical: 0.0),
  //     child: widget.orderDetailsModel!.productDetails!.taxModel == 'exclude'?
  //     Text('${getTranslated('tax', context)} ${PriceConverter.convertPrice(context, widget.orderDetailsModel!.tax)}',
  //         style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge?.color)):
  //     Text('${getTranslated('tax', context)} ${widget.orderDetailsModel!.productDetails!.taxModel}',
  //         style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge?.color))),

  // const SizedBox(height: Dimensions.paddingSizeExtraSmall),
  Row _buildMainRow(BuildContext context, OrderDetailsModel model,
      DigitalVariation? digitalVariation, Variation? variation) {
    return Row(mainAxisAlignment: MainAxisAlignment.start, children: [
      _buildOrderDetailsModelStack(context),
      const SizedBox(width: Dimensions.paddingSizeDefault),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOrderDetailsModelText3(context),
              _buildPriceRow(context, model, digitalVariation, variation),
              (model.variant != null && model.variant!.isNotEmpty)
                  ? _buildOrderDetailsModelPadding(context)
                  : const SizedBox(),
              _buildQtyRow(context),
            ]),
      ),
    ]);
  }

  Row _buildPriceRow(BuildContext context, OrderDetailsModel model,
      DigitalVariation? digitalVariation, Variation? variation) {
    final details = model.productDetails!;
    final currentPrice = _currentPrice(model, digitalVariation, variation);
    return Row(
      children: [
        (details.discount! > 0 && details.discount != null)
            ? Text(
                PriceConverter.convertPrice(context, currentPrice),
                style: titilliumRegular.copyWith(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: Dimensions.fontSizeSmall,
                    decoration: TextDecoration.lineThrough),
              )
            : const SizedBox(),
        _buildOrderDetailsModelSizedBox(),
        _buildOrderDetailsModelText(
            context, model, digitalVariation, variation),
      ],
    );
  }

  Widget _buildDigitalSection(BuildContext context) {
    if (widget.orderDetailsModel!.productDetails!.productType != 'digital') {
      return const SizedBox();
    }
    return Consumer<OrderDetailsController>(
      builder: (context, orderDetailsController, _) =>
          _buildDigitalRow(context, orderDetailsController),
    );
  }

  Row _buildDigitalRow(
      BuildContext context, OrderDetailsController orderDetailsController) {
    return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildProductNotUploadedYetInkWell(context, orderDetailsController),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          widget.orderDetailsModel!.productDetails!.digitalProductType ==
                  'ready_after_sell'
              ? Expanded(
                  child: Column(children: [
                    InkWell(
                      onTap: () => _pickDigitalProductFile(
                          context, orderDetailsController),
                      child: _buildOrderDetailsModelBuilder(),
                    ),
                    fileNamed != null
                        ? _buildOrderDetailsControllerInkWell(
                            context, orderDetailsController)
                        : const SizedBox(),
                  ]),
                )
              : const SizedBox()
        ]);
  }

  List<String> _digitalUploadExtensions() {
    final allowedFileExtensions = <String>[];
    allowedFileExtensions.addAll(AppConstants.disallowedExtensions);
    if (AppConstants.demo) {
      allowedFileExtensions.addAll(['zip']);
    }
    return allowedFileExtensions;
  }

  Future<void> _pickDigitalProductFile(BuildContext context,
      OrderDetailsController orderDetailsController) async {
    final allowedFileExtensions = _digitalUploadExtensions();
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedFileExtensions,
    );
    bool hasInvalidFile = false;
    if (result != null) {
      if (allowedFileExtensions
          .contains(result.files.first.extension?.toLowerCase())) {
        hasInvalidFile = true;
        result = null;
      }
    }
    if (hasInvalidFile) {
      showCustomSnackBarWidget(
          '${getTranslated('invalid_file_type', Get.context!)} ',
          Get.context!,
          sanckBarType: SnackBarType.error);
    }
    ConfigModel? configModel =
        Provider.of<SplashController>(Get.context!, listen: false).configModel;
    final maxSize = configModel?.systemGeneralFileUploadMaxSize ??
        AppConstants.fileImageMaxLimit;
    if (result != null) {
      final oversized = await _acceptPickedDigitalFile(
          result, maxSize, orderDetailsController);
      if (oversized && context.mounted) {
        showCustomSnackBarWidget(
            '${getTranslated('maximum_image_size', context)} ${maxSize}MB',
            context,
            sanckBarType: SnackBarType.warning);
      }
    }
  }

  Future<bool> _acceptPickedDigitalFile(FilePickerResult result, int maxSize,
      OrderDetailsController orderDetailsController) async {
    file = File(result.files.single.path!);
    double fileSizeInMB = ImageValidationHelper.getFileSizeFromFile(file!);
    if (fileSizeInMB > maxSize) return true;
    fileSize = await file!.length();
    fileNamed = result.files.first;
    orderDetailsController.setSelectedFileName(file);
    return false;
  }

  SizedBox _buildOrderDetailsModelSizedBox() {
    return SizedBox(
    width: widget.orderDetailsModel!
                .productDetails!.discount! >
            0
        ? Dimensions.paddingSizeDefault
        : 0);
  }

  SizedBox _buildOrderDetailsModelSizedBox2() {
    return SizedBox(
    height: widget.orderDetailsModel!.productDetails!
                .productType ==
            'digital'
        ? Dimensions.paddingSizeSmall
        : 0);
  }

  Stack _buildOrderDetailsModelStack(BuildContext context) {
    return Stack(children: [
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
              Dimensions.paddingSizeExtraSmall),
          border: Border.all(
              width: .5,
              color: Theme.of(context)
                  .primaryColor
                  .withValues(alpha: .125)),
        ),
        height: Dimensions.imageSize,
        width: Dimensions.imageSize,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CustomImageWidget(
                height: Dimensions.imageSize,
                width: Dimensions.imageSize,
                image:
                    '${widget.orderDetailsModel!.productDetails?.thumbnailFullUrl?.path}')),
      ),
      if ((widget.orderDetailsModel?.productDetails?.discount ??
                  0) >
              0 ||
          widget.orderDetailsModel?.productDetails
                  ?.clearanceSale !=
              null)
        _buildPositioned(context),
    ]);
  }

  Positioned _buildPositioned(BuildContext context) {
    return Positioned(
    top: 10,
    left: 0,
    child: Container(
      height: 20,
      padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: const BorderRadius.only(
            topRight: Radius.circular(
                Dimensions.paddingSizeExtraSmall),
            bottomRight: Radius.circular(
                Dimensions.paddingSizeExtraSmall)),
      ),
      child: Center(
        child: _buildOrderDetailsModelText2(context),
      ),
    ));
  }

  Text _buildOrderDetailsModelText2(BuildContext context) {
    return Text(
    widget.orderDetailsModel?.productDetails
                ?.clearanceSale !=
            null
        ? PriceConverter.percentageCalculation(
            context,
            widget.orderDetailsModel
                ?.productDetails?.unitPrice,
            widget
                .orderDetailsModel
                ?.productDetails
                ?.clearanceSale
                ?.discountAmount,
            widget
                .orderDetailsModel
                ?.productDetails
                ?.clearanceSale
                ?.discountType,
          )
        : PriceConverter.percentageCalculation(
            context,
            widget.orderDetailsModel
                ?.productDetails?.unitPrice,
            widget.orderDetailsModel
                ?.productDetails?.discount,
            widget.orderDetailsModel
                ?.productDetails?.discountType,
          ),
    style: titilliumRegular.copyWith(
      color: Theme.of(context).cardColor,
      fontSize: Dimensions.fontSizeSmall,
    ));
  }

  Text _buildOrderDetailsModelText3(BuildContext context) {
    return Text(
    widget.orderDetailsModel!.productDetails
            ?.name ??
        '',
    style: titilliumSemiBold.copyWith(
        fontSize: Dimensions.fontSizeDefault,
        color: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.color),
    maxLines: 1,
    overflow: TextOverflow.ellipsis);
  }

  Text _buildOrderDetailsModelText(BuildContext context, OrderDetailsModel model,
      DigitalVariation? digitalVariation, Variation? variation) {
    final details = model.productDetails!;
    return Text(
      PriceConverter.convertPrice(
          context,
          _currentPrice(model, digitalVariation, variation),
          discount: details.discount,
          discountType: details.discountType),
      style: titilliumSemiBold.copyWith(
          color: Theme.of(context).primaryColor),
    );
  }

  Padding _buildOrderDetailsModelPadding(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 0.0),
      child: Text(
          widget.orderDetailsModel!.variant!,
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color:
                Theme.of(context).disabledColor,
          )),
    );
  }

  Row _buildQtyRow(BuildContext context) {
    return Row(children: [
      Text(getTranslated('qty', context)!,
          style: titilliumRegular.copyWith(
              color: Theme.of(context).hintColor)),
      Text(': ${widget.orderDetailsModel!.qty}',
          style: titilliumRegular.copyWith(
              color: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.color))
    ]);
  }

  InkWell _buildProductNotUploadedYetInkWell(BuildContext context, OrderDetailsController orderDetailsController) {
    return InkWell(
      onTap: () async {
        if (widget
                    .orderDetailsModel!
                    .productDetails!
                    .digitalProductType ==
                'ready_after_sell' &&
            widget.orderDetailsModel!
                    .digitalFileAfterSell ==
                null) {
          showCustomSnackBarWidget(
              getTranslated(
                  'product_not_uploaded_yet',
                  context),
              context,
              isToaster: true);
        } else {
          _downloadProduct(widget.index!);
        }
      },
      child: _buildIndexContainer(context, orderDetailsController),
    );
  }

  Container _buildIndexContainer(BuildContext context, OrderDetailsController orderDetailsController) {
    return Container(
      height: 38,
      width: 120,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
              Dimensions.paddingSizeExtraSmall),
          color: Theme.of(context).primaryColor),
      alignment: Alignment.center,
      child: (orderDetailsController
                  .isDownloadLoading &&
              orderDetailsController
                      .downloadIndex ==
                  widget.index)
          ? const SizedBox(
              height: 25,
              width: 25,
              child: CircularProgressIndicator(
                  color: Colors.white))
          : Center(
              child: _buildDownloadRow(context)),
    );
  }

  Row _buildDownloadRow(BuildContext context) {
    return Row(
      mainAxisAlignment:
          MainAxisAlignment.center,
      children: [
        Text(
            '${getTranslated('download', context)}',
            style: robotoRegular.copyWith(
                fontSize: Dimensions
                    .fontSizeSmall,
                color: Colors.white)),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        SizedBox(
            width: Dimensions
                .iconSizeDefault,
            child: Image.asset(
                Images.download,
                color: Colors.white))
      ],
    );
  }

  Builder _buildOrderDetailsModelBuilder() {
    return Builder(builder: (context) {
      return Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          crossAxisAlignment:
              CrossAxisAlignment.center,
          children: [
            widget.orderDetailsModel!
                            .digitalFileAfterSell !=
                        null &&
                    fileNamed == null
                ? Text(
                    widget
                        .orderDetailsModel!
                        .digitalFileAfterSell!,
                    maxLines: 2,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style: robotoRegular
                        .copyWith())
                : Text(
                    fileNamed != null
                        ? fileNamed
                                ?.name ??
                            ''
                        : '',
                    maxLines: 2,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style: robotoRegular
                        .copyWith()),
            fileNamed == null
                ? _buildContainer(context)
                : const SizedBox(),
          ]);
    });
  }

  Container _buildContainer(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets
              .only(
              left: 5),
      height: 38,
      decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(
                  Dimensions
                      .paddingSizeExtraSmall),
          color: Theme.of(
                  context)
              .colorScheme
              .onTertiaryContainer),
      alignment: Alignment
          .center,
      child: Center(
          child: _buildChooseFileRow(context)),
    );
  }

  Row _buildChooseFileRow(BuildContext context) {
    return Row(
      mainAxisAlignment:
          MainAxisAlignment
              .center,
      children: [
        Text(
          '${getTranslated('choose_file', context)}',
          style: robotoRegular.copyWith(
              fontSize:
                  Dimensions
                      .fontSizeSmall,
              color: Colors
                  .white),
        ),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        RotatedBox(
          quarterTurns:
              2,
          child: SizedBox(
              width: Dimensions
                  .iconSizeDefault,
              child: Image.asset(
                  Images
                      .download,
                  color:
                      Colors.white)),
        )
      ],
    );
  }

  InkWell _buildOrderDetailsControllerInkWell(BuildContext context, OrderDetailsController orderDetailsController) {
    return InkWell(
      onTap: () {
        Provider.of<OrderDetailsController>(
                context,
                listen: false)
            .uploadReadyAfterSellDigitalProduct(
                context,
                orderDetailsController
                    .selectedFileForImport,
                Provider.of<AuthController>(
                        context,
                        listen:
                            false)
                    .getUserToken(),
                widget
                    .orderDetailsModel!
                    .id
                    .toString());
      },
      child: _buildCircularProgressIndicatorContainer(context, orderDetailsController),
    );
  }

  Container _buildCircularProgressIndicatorContainer(BuildContext context, OrderDetailsController orderDetailsController) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius
            .circular(Dimensions
                .paddingSizeExtraSmall),
        color: Theme.of(context)
            .colorScheme
            .onTertiaryContainer,
      ),
      alignment: Alignment.center,
      child: Center(
          child: orderDetailsController
                  .isUploadLoading
              ? SizedBox(
                  height: 25,
                  width: 25,
                  child: CircularProgressIndicator(
                      color: Theme.of(
                              context)
                          .cardColor))
              : _buildUploadRow(context)),
    );
  }

  Row _buildUploadRow(BuildContext context) {
    return Row(
    mainAxisAlignment:
        MainAxisAlignment
            .center,
    children: [
        Text(
          '${getTranslated('upload', context)}',
          style: robotoRegular.copyWith(
              fontSize: Dimensions
                  .fontSizeSmall,
              color:
                  Theme.of(context).cardColor),
        ),
        const SizedBox(
            width: Dimensions
                .paddingSizeSmall),
        RotatedBox(
          quarterTurns:
              2,
          child:
              SizedBox(
            width: Dimensions
                .iconSizeDefault,
            child: Image.asset(
                Images
                    .downloadFile,
                color:
                    Theme.of(context).cardColor),
          ),
        ),
      ]);
  }

  void _downloadProduct(int index) {
    String url = widget.orderDetailsModel!.productDetails!.digitalProductType ==
            'ready_after_sell'
        ? '${widget.orderDetailsModel?.digitalFileAfterSellFullUrl?.path}'
        : '${widget.orderDetailsModel?.productDetails?.digitalFileReadyFullUrl?.path}';

    String filename = widget
                .orderDetailsModel!.productDetails!.digitalProductType ==
            'ready_after_sell'
        ? '${widget.orderDetailsModel?.digitalFileAfterSellFullUrl?.key}'
        : '${widget.orderDetailsModel?.productDetails?.digitalFileReadyFullUrl?.key}';

    Provider.of<OrderDetailsController>(context, listen: false)
        .productDownload(url: url, fileName: filename, index: index);
  }
}
