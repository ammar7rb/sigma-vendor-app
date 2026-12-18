import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/coupon/domain/models/coupon_model.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/coupon/controllers/coupon_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_date_picker_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_drop_down_item_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_field_with_title_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/customer_search_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';

class AddNewCouponScreen extends StatefulWidget {
  final Coupons? coupons;
  const AddNewCouponScreen({super.key, this.coupons});

  @override
  State<AddNewCouponScreen> createState() => _AddNewCouponScreenState();
}

class _AddNewCouponScreenState extends State<AddNewCouponScreen> {

  TextEditingController couponTitleController = TextEditingController();
  TextEditingController limitController = TextEditingController();
  TextEditingController couponCodeController = TextEditingController();
  TextEditingController discountAmountController = TextEditingController();
  TextEditingController minimumPurchaseController = TextEditingController();
  TextEditingController maximumDiscountController = TextEditingController();

  bool update = false;
  bool _eligibilityChecked = false;
  bool _canCreateCoupon = true;

  @override
  void initState() {
    update = widget.coupons != null ? true: false;

    if(update){
      couponTitleController.text = widget.coupons!.title!;
      couponCodeController.text = widget.coupons!.code!;
      discountAmountController.text =  widget.coupons?.discountType == 'amount' ?  PriceConverter.convertPriceWithoutSymbol(Get.context!, widget.coupons!.discount) : widget.coupons!.discount.toString();
      minimumPurchaseController.text =  PriceConverter.convertPriceWithoutSymbol(Get.context!, widget.coupons!.minPurchase);
      limitController.text = widget.coupons!.limit.toString();
      maximumDiscountController.text =   PriceConverter.convertPriceWithoutSymbol(Get.context!, widget.coupons!.maxDiscount);
      Provider.of<CouponController>(context, listen: false).startDate = DateTime.parse(widget.coupons!.startDate!);
      Provider.of<CouponController>(context, listen: false).endDate = DateTime.parse(widget.coupons!.expireDate!);
    } else {
      Provider.of<CouponController>(context, listen: false).clearCouponData();
      // A direct route to this form still requires the server-owned package coupon quota.
      Future.microtask(_checkCouponEligibility);
    }
    Provider.of<CouponController>(context, listen: false).getCouponCustomerList(context,'');
    if(Provider.of<CouponController>(context, listen: false).customerSelectedName == ''){
      Provider.of<CouponController>(context, listen: false).searchCustomerController.text = 'All Customer';
      Provider.of<CouponController>(context, listen: false).setCustomerInfo( 0,  'All Customer', false);
    }
    super.initState();
  }
  @override
  Widget build(BuildContext context) {
    if (!update && !_eligibilityChecked) {
      return Scaffold(
        appBar: CustomAppBarWidget(title: getTranslated('coupon_setup', context)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (!update && !_canCreateCoupon) {
      return _buildCouponSetupScaffold(context);
    }

    return Scaffold(
      appBar: CustomAppBarWidget(title: getTranslated('coupon_setup', context)),
      body: Consumer<CouponController>(
        builder: (context, coupon, _) => _buildFormBody(context, coupon),
      ),
    );
  }

  Widget _buildFormBody(BuildContext context, CouponController coupon) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: SingleChildScrollView(
          child: _buildCouponFormFields(context, coupon),
        ),
      ),
      _buildSubmitBar(context),
    ]);
  }

  Column _buildCouponFormFields(BuildContext context, CouponController coupon) {
    return Column(
      children: [
        ..._buildBaseFormFields(context, coupon),
        ..._buildDiscountFormFields(context, coupon),
        ..._buildPurchaseAndDateFields(context, coupon),
      ],
    );
  }

  List<Widget> _buildBaseFormFields(BuildContext context, CouponController coupon) {
    return [
      const SizedBox(height: Dimensions.paddingSizeSmall),
      _buildCouponCustomDropDownItemWidget(coupon, context),
      _buildSelectCustomerAlign(context),
      _buildArrowDropDownGestureDetector(context, coupon),
      const SizedBox(height: Dimensions.paddingSizeMedium,),
      _buildCouponTitleCustomFieldWithTitleWidget(context),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
        child: _buildCouponCodeColumn(context),
      ),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),
      _buildLimitForSameUserCustomFieldWithTitleWidget(context),
    ];
  }

  List<Widget> _buildDiscountFormFields(BuildContext context, CouponController coupon) {
    return [
      coupon.selectedCouponType == 'discount_on_purchase'?
      const SizedBox(height: Dimensions.paddingSizeMedium):const SizedBox.shrink(),
      coupon.selectedCouponType == 'discount_on_purchase'?
      _buildCouponCustomDropDownItemWidget2(coupon, context):const SizedBox.shrink(),
      coupon.selectedCouponType == 'discount_on_purchase'?
      const SizedBox(height: Dimensions.paddingSizeExtraSmall): const SizedBox.shrink(),
      coupon.selectedCouponType == 'discount_on_purchase'?
      _buildDiscountAmountCustomFieldWithTitleWidget(context):const SizedBox.shrink(),
    ];
  }

  List<Widget> _buildPurchaseAndDateFields(BuildContext context, CouponController coupon) {
    return [
      const SizedBox(height: Dimensions.paddingSizeMedium),
      _buildMinimumPurchaseCustomFieldWithTitleWidget(context),
      if(coupon.discountTypeName == 'percentage')
        const SizedBox(height: Dimensions.paddingSizeMedium),
      if(coupon.selectedCouponType != 'free_delivery' && coupon.discountTypeName == 'percentage')
        _buildMaximumDiscountCustomFieldWithTitleWidget(context),
      const SizedBox(height: Dimensions.paddingSizeDefault),
      _buildStartDateRow(context, coupon),
      const SizedBox(height: Dimensions.paddingSizeMedium),
    ];
  }

  Widget _buildSubmitBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: ThemeShadow.getShadow(context),
      ),
      child: Consumer<CouponController>(
        builder: (context, coupon, _) {
          return Consumer<CartController>(
            builder: (context, customer, _) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraLarge),
                child: coupon.isAdd?
                const Center(
                  child: SizedBox(width: 40,height: 40,
                      child: CircularProgressIndicator()),
                ):
                _buildSubmitButton(context, coupon),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSubmitButton(BuildContext context, CouponController coupon) {
    return CustomButtonWidget(
      btnTxt: update ? getTranslated('update', context) : getTranslated('submit', context),
      onTap: () => _submitCoupon(context, coupon),
    );
  }

  String? _couponValidationMessage(BuildContext context, CouponController coupon) {
    return _couponRequiredFieldsMessage(context, coupon) ??
        _couponValueRulesMessage(context, coupon);
  }

  String? _couponRequiredFieldsMessage(BuildContext context, CouponController coupon) {
    final couponTitle = couponTitleController.text.trim();
    final couponCode = couponCodeController.text.trim();
    final limit = limitController.text.trim();
    final discountAmount = discountAmountController.text.trim();
    final minimumPurchase = minimumPurchaseController.text.trim();
    final maxDiscount = maximumDiscountController.text.trim();
    final couponType = coupon.selectedCouponType;
    if (couponTitle.isEmpty) {
      return getTranslated('coupon_title_is_required', context);
    } else if (couponCode.isEmpty) {
      return getTranslated('coupon_code_is_required', context);
    } else if (int.tryParse(limit) == null) {
      return getTranslated('limit_is_required', context);
    } else if (!(double.tryParse(discountAmount)?.isFinite ?? false) && coupon.selectedCouponType == 'discount_on_purchase') {
      return getTranslated('amount_is_required', context);
    } else if (!(double.tryParse(minimumPurchase)?.isFinite ?? false)) {
      return getTranslated('minimum_purchase_is_required', context);
    } else if ((maxDiscount.isNotEmpty || (couponType != 'free_delivery' && coupon.discountTypeName == 'percentage')) &&
        !(double.tryParse(maxDiscount)?.isFinite ?? false)) {
      return getTranslated('max_discount_is_required', context);
    } else if (coupon.startDate == null && !update) {
      return getTranslated('start_date_is_required', context);
    } else if (coupon.endDate == null && !update) {
      return getTranslated('end_date_is_required', context);
    }
    return null;
  }

  String? _couponValueRulesMessage(BuildContext context, CouponController coupon) {
    final couponType = coupon.selectedCouponType;
    final discountAmount = discountAmountController.text.trim();
    if (couponType == 'free_delivery') return null;
    if (!(double.tryParse(discountAmount)?.isFinite ?? false)) return getTranslated('amount_is_required', context);
    if (coupon.discountTypeName == 'percentage' && double.parse(discountAmount) > 100) {
      return getTranslated('discount_amount_should_be_less_then', context);
    } else if (couponType == 'free_delivery') return null;
    if (!(double.tryParse(discountAmount)?.isFinite ?? false)) return getTranslated('amount_is_required', context);
    if (coupon.discountTypeName == 'amount' && double.parse(discountAmountController.text) > double.parse(minimumPurchaseController.text)) {
      return getTranslated('minimum_purchase_amount_should_be_greater_than_the_discount_amount', context);
    }
    return null;
  }

  void _submitCoupon(BuildContext context, CouponController coupon) {
    final message = _couponValidationMessage(context, coupon);
    if (message != null) {
      showCustomSnackBarWidget(message, context, sanckBarType: SnackBarType.warning);
      return;
    }
    final coupons = Coupons(
      id: update? widget.coupons!.id: null,
      title: couponTitleController.text.trim(),
      couponType: coupon.selectedCouponType,
      customerId: coupon.selectedCustomerIdForCoupon,
      code: couponCodeController.text.trim(),
      limit: int.parse(limitController.text.trim()),
      discountType: coupon.discountTypeName,
      discount: coupon.selectedCouponType == 'discount_on_purchase'
          ? double.parse(discountAmountController.text.trim())
          : 0,
      minPurchase: double.parse(minimumPurchaseController.text.trim()),
      maxDiscount: maximumDiscountController.text.trim().isNotEmpty
          ? double.parse(maximumDiscountController.text.trim())
          : 0,
      startDate: coupon.dateFormat
          .format(coupon.startDate ?? DateTime.now())
          .toString(),
      expireDate: coupon.dateFormat
          .format(coupon.endDate ?? DateTime.now())
          .toString(),
    );
    coupon.addNewCoupon(context, coupons, update);
  }

  Align _buildSelectCustomerAlign(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall, Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall),
        child: Text(getTranslated('select_customer', context)!, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color))
      ),
    );
  }

  Scaffold _buildCouponSetupScaffold(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: getTranslated('coupon_setup', context)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.lock_outline, size: 40, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Text(getTranslated('coupon_no_quota', context) ?? '', textAlign: TextAlign.center),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerPackageScreen())),
              icon: const Icon(Icons.inventory_2_outlined),
              label: Text(getTranslated('view_packages', context) ?? ''),
            ),
          ]),
        ),
      ),
    );
  }

  CustomDropDownItemWidget _buildCouponCustomDropDownItemWidget(CouponController coupon, BuildContext context) {
    return CustomDropDownItemWidget(
      title: 'coupon_type',
      widget: DropdownButtonFormField<String>(
        initialValue: coupon.selectedCouponType,
        isExpanded: true,
        decoration: const InputDecoration(border: InputBorder.none),
        iconSize: 24, elevation: 16, style: robotoRegular,
        onChanged: (value) {
          coupon.setSelectedCouponType(value);
        },
        items: coupon.couponTypeList.map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(getTranslated(value, context)!,
                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color)),
          );
        }).toList(),
      ),
    );
  }

  GestureDetector _buildArrowDropDownGestureDetector(BuildContext context, CouponController coupon) {
    return GestureDetector(onTap: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> const CustomerSearchScreen(isCoupon: true,))),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Container(width: MediaQuery.of(context).size.width,
          decoration: BoxDecoration(border: Border.all(width: .25, color: Theme.of(context).hintColor.withValues(alpha:.75)),
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)),
          child: Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: Row(children: [
              Expanded(child: Text(coupon.searchCustomerController.text, style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color))),
              Icon(Icons.arrow_drop_down, color: Theme.of(context).hintColor)
            ],
            ),
          )),
      )
    );
  }

  CustomFieldWithTitleWidget _buildCouponTitleCustomFieldWithTitleWidget(BuildContext context) {
    return CustomFieldWithTitleWidget(
      isCoupon: true,
      title: getTranslated('coupon_title', context),
      customTextField: CustomTextFieldWidget(
        border: true,
        controller: couponTitleController,
        hintText: getTranslated('coupon_title_hint', context),
      ),
    );
  }

  Column _buildCouponCodeColumn(BuildContext context) {
    return Column(children: [
      Row(children: [
        Text(getTranslated('coupon_code', context)!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color)),

        const Spacer(),
        InkWell(
          splashColor: Colors.transparent,
          onTap: () {
            const chars = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz1234567890';
            Random rnd = Random();

            String getRandomString(int length) => String.fromCharCodes(Iterable.generate(
                length, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
            var code = getRandomString(10);
            couponCodeController.text = code.toString();
          },
          child: Text(getTranslated('generate_code', context)!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).primaryColor))),
      ],
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      CustomTextFieldWidget(
        controller: couponCodeController,
        border: true,
        textInputAction: TextInputAction.next,
        textInputType: TextInputType.text,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]'))],
        hintText: '${getTranslated('example', context)}: ze5uzkyu0s',
      ),
    ],);
  }

  CustomFieldWithTitleWidget _buildLimitForSameUserCustomFieldWithTitleWidget(BuildContext context) {
    return CustomFieldWithTitleWidget(
      isCoupon: true,
      title: getTranslated('limit_for_same_user', context),
      customTextField: CustomTextFieldWidget(
        border: true,
        isAmount: true,
        controller: limitController,
        hintText: getTranslated('limit_user_hint', context),
      ),

    );
  }

  CustomDropDownItemWidget _buildCouponCustomDropDownItemWidget2(CouponController coupon, BuildContext context) {
    return CustomDropDownItemWidget(
      title: 'discount_type',
      widget: DropdownButtonFormField<String>(
        initialValue: coupon.discountTypeName,
        isExpanded: true,
        decoration: const InputDecoration(border: InputBorder.none),
        iconSize: 24, elevation: 16, style: robotoRegular,
        onChanged: (value) {
          coupon.setSelectedDiscountNameType(value);
        },
        items: coupon.discountTypeList.map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(getTranslated(value, context)!,
                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color)),
          );
        }).toList(),
      ),
    );
  }

  CustomFieldWithTitleWidget _buildDiscountAmountCustomFieldWithTitleWidget(BuildContext context) {
    return CustomFieldWithTitleWidget(
      isCoupon: true,
      title: getTranslated('discount_amount', context),
      customTextField: CustomTextFieldWidget(
        border: true,
        isAmount: true,
        controller: discountAmountController,
        hintText: getTranslated('discount_amount_hint', context),
      ),

    );
  }

  CustomFieldWithTitleWidget _buildMinimumPurchaseCustomFieldWithTitleWidget(BuildContext context) {
    return CustomFieldWithTitleWidget(
      isCoupon: true,
      title: getTranslated('minimum_purchase', context),
      customTextField: CustomTextFieldWidget(
        border: true,
        isAmount: true,
        textInputAction: TextInputAction.done,
        controller: minimumPurchaseController,
        hintText: getTranslated('minimum_purchase_hint', context),
      ),
    );
  }

  CustomFieldWithTitleWidget _buildMaximumDiscountCustomFieldWithTitleWidget(BuildContext context) {
    return CustomFieldWithTitleWidget(
    isCoupon: true,
    title: getTranslated('maximum_discount', context),
    customTextField: CustomTextFieldWidget(
        border: true,
        isAmount: true,
        textInputAction: TextInputAction.done,
        controller: maximumDiscountController,
        hintText: getTranslated('minimum_purchase_hint', context)));
  }

  Row _buildStartDateRow(BuildContext context, CouponController coupon) {
    return Row(children: [
      Expanded(child: CustomDatePickerWidget(
        title: getTranslated('start_date', context),
        image: Images.calenderIcon,
        text: coupon.startDate != null ?
        coupon.dateFormat.format(coupon.startDate!).toString() : getTranslated('select_date', context),
        selectDate: () => coupon.selectDate("start", context),
      )),

      Expanded(child: CustomDatePickerWidget(
        title: getTranslated('expire_date', context),
        image: Images.calenderIcon,
        text: coupon.endDate != null ?
        coupon.dateFormat.format(coupon.endDate!).toString() : getTranslated('select_date', context),
        selectDate: () => coupon.selectDate("end", context),
      )),
    ],);
  }

  Future<void> _checkCouponEligibility() async {
    final couponController = Provider.of<CouponController>(context, listen: false);
    if (couponController.couponModel == null) {
      await couponController.getCouponList(context, 1);
    }
    if (!mounted) return;

    final entitlement = couponController.couponModel?.couponEntitlement;
    // A failed entitlement request remains protected by the create API and does not falsely block the seller.
    setState(() {
      _canCreateCoupon = entitlement?.allowed ?? true;
      _eligibilityChecked = true;
    });
  }
}
