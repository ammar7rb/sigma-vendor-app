import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/controllers/bank_info_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';

class BankEditingScreen extends StatefulWidget {
  final ProfileInfoModel? sellerModel;
  const BankEditingScreen({super.key, required this.sellerModel});
  @override
  BankEditingScreenState createState() => BankEditingScreenState();
}

class BankEditingScreenState extends State<BankEditingScreen> {
  TextEditingController? _bankNameController;
  TextEditingController? _branchController;
  TextEditingController? _holderNameController;
  TextEditingController? _accountController;
  final FocusNode _bankNameNode = FocusNode();
  final FocusNode _branchNode = FocusNode();
  final FocusNode _holderNameNode = FocusNode();
  final FocusNode _accountNode = FocusNode();
  GlobalKey<FormState>? _formKeyLogin;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  Future<void> _updateUserAccount() async {
    final bankInfo =
        Provider.of<BankInfoController>(context, listen: false).bankInfo;
    final validationKey = _validateAccountFields(bankInfo);
    if (validationKey != null) {
      _showAccountError(validationKey);
      return;
    }
    ProfileInfoModel updateUserInfoModel = bankInfo ?? ProfileInfoModel();
    updateUserInfoModel.bankName = _bankNameController?.text ?? "";
    updateUserInfoModel.branch = _branchController?.text ?? "";
    updateUserInfoModel.holderName = _holderNameController?.text ?? '';
    updateUserInfoModel.accountNo = _accountController?.text ?? '';
    ProfileInfoModel userInfo =
        Provider.of<ProfileController>(context, listen: false).userInfoModel!;
    ProfileBody sellerBody = _buildSellerProfileBody(userInfo);

    await Provider.of<BankInfoController>(context, listen: false)
        .updateBankInfo(
      context,
      updateUserInfoModel,
      sellerBody,
      Provider.of<AuthController>(context, listen: false).getUserToken(),
    )
        .then((response) {
      if (response!.isSuccess) {
        Navigator.pop(Get.context!);
      } else {
        showCustomSnackBarWidget(response.message, Get.context!);
      }
    });
  }

  String? _validateAccountFields(ProfileInfoModel? bankInfo) {
    String bankName = _bankNameController!.text.trim();
    String branchName = _branchController!.text.trim();
    String holderName = _holderNameController!.text.trim();
    String account = _accountController!.text.trim();

    if (bankInfo != null &&
        bankInfo.bankName == _bankNameController!.text &&
        bankInfo.branch == _branchController!.text &&
        bankInfo.holderName == _holderNameController!.text &&
        bankInfo.accountNo == _accountController!.text) {
      return 'change_something';
    } else if (bankName.isEmpty) {
      return 'enter_bank_name';
    } else if (branchName.isEmpty) {
      return 'enter_branch_name';
    } else if (holderName.isEmpty) {
      return 'enter_holder_name';
    } else if (account.isEmpty) {
      return 'enter_account_no';
    }
    return null;
  }

  void _showAccountError(String messageKey) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(getTranslated(messageKey, context)!),
        backgroundColor: Theme.of(context).colorScheme.error));
  }

  ProfileBody _buildSellerProfileBody(ProfileInfoModel userInfo) {
    return ProfileBody(
      sMethod: '_put',
      fName: userInfo.fName,
      lName: userInfo.lName,
      image: userInfo.image,
      bankName: _bankNameController?.text ?? "",
      branch: _branchController?.text ?? "",
      accountNo: _accountController?.text ?? '',
      holderName: _holderNameController?.text ?? '',
    );
  }

  @override
  void initState() {
    super.initState();
    _formKeyLogin = GlobalKey<FormState>();
    _bankNameController = TextEditingController();
    _branchController = TextEditingController();
    _holderNameController = TextEditingController();
    _accountController = TextEditingController();
    _bankNameController!.text = widget.sellerModel?.bankName ?? '';
    _branchController!.text = widget.sellerModel?.branch ?? '';
    _holderNameController!.text = widget.sellerModel?.holderName ?? '';
    _accountController!.text = widget.sellerModel?.accountNo ?? '';
  }

  @override
  void dispose() {
    _bankNameController!.dispose();
    _branchController!.dispose();
    _holderNameController!.dispose();
    _accountController!.dispose();
    _bankNameNode.dispose();
    _branchNode.dispose();
    _holderNameNode.dispose();
    _accountNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: CustomAppBarWidget(
        title: getTranslated('bank_info', context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Consumer<AuthController>(
          builder: (context, authProvider, child) => Form(
            key: _formKeyLogin,
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: _buildAccountFields(context),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAccountFields(BuildContext context) {
    return [
      _buildFieldLabel(context, 'holder_name'),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      _buildHolderNameHintCustomTextFieldWidget(context),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      _buildFieldLabel(context, 'bank_name'),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      _buildBankNameHintCustomTextFieldWidget(context),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      _buildFieldLabel(context, 'branch_name'),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      _buildBranchNameHintCustomTextFieldWidget(context),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      _buildFieldLabel(context, 'account_no'),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      _buildAccountNoHintCustomTextFieldWidget(context),
      // for save button
      const SizedBox(height: Dimensions.paddingSizeButton),

      _buildSaveContainer(context),
    ];
  }

  Text _buildFieldLabel(BuildContext context, String title) {
    return Text(getTranslated(title, context)!,
        style: titilliumRegular.copyWith(
            fontSize: Dimensions.fontSizeDefault,
            color: Theme.of(context).hintColor));
  }

  CustomTextFieldWidget _buildBranchNameHintCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      border: true,
      hintText: getTranslated('branch_name_hint', context),
      focusNode: _branchNode,
      controller: _branchController,
      textInputType: TextInputType.text,
      textInputAction: TextInputAction.next,
    );
  }

  CustomTextFieldWidget _buildAccountNoHintCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      border: true,
      hintText: getTranslated('account_no_hint', context),
      controller: _accountController,
      focusNode: _accountNode,
      textInputAction: TextInputAction.done,
      textInputType: TextInputType.number,
    );
  }

  CustomTextFieldWidget _buildHolderNameHintCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      border: true,
      hintText: getTranslated('holder_name_hint', context),
      controller: _holderNameController,
      focusNode: _holderNameNode,
      nextNode: _bankNameNode,
      textInputAction: TextInputAction.next,
      textInputType: TextInputType.text,
    );
  }

  CustomTextFieldWidget _buildBankNameHintCustomTextFieldWidget(BuildContext context) {
    return CustomTextFieldWidget(
      border: true,
      hintText: getTranslated('bank_name_hint', context),
      focusNode: _bankNameNode,
      nextNode: _branchNode,
      controller: _bankNameController,
      textInputType: TextInputType.text,
      textInputAction: TextInputAction.next,
    );
  }

  Container _buildSaveContainer(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
          vertical: Dimensions.paddingSizeSmall),
      child: !Provider.of<BankInfoController>(context).isLoading
          ? CustomButtonWidget(
              onTap: _updateUserAccount,
              btnTxt: getTranslated('save', context))
          : Center(
              child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).primaryColor))),
    );
  }
}
