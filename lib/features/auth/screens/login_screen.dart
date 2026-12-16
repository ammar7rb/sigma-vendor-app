import 'package:sixvalley_vendor_app/features/auth/screens/suspended_account_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/helper/egypt_phone_helper.dart';
import 'package:sixvalley_vendor_app/helper/email_checker.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/registration_screen.dart';
import 'package:sixvalley_vendor_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/password_support_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  /// One field for both: an Egyptian mobile (sent in local form) or an email.
  /// Null when the input is neither.
  static String? identity(String input) {
    final value = input.trim();
    if (EgyptPhoneHelper.isValidLocal(value)) {
      return EgyptPhoneHelper.normalizeLocal(value);
    }
    return value.isEmpty || EmailChecker.isNotValid(value) ? null : value;
  }

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  TextEditingController? _emailController;
  TextEditingController? _passwordController;
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    if (_emailController == null) {
      _emailController = TextEditingController();
      _passwordController = TextEditingController();
    }

    if (!Provider.of<AuthController>(context, listen: false).isUnAuthorize) {
      _emailController!.text =
          (Provider.of<AuthController>(context, listen: false).getUserEmail());
      _passwordController!.text =
          (Provider.of<AuthController>(context, listen: false)
              .getUserPassword());
      Provider.of<AuthController>(Get.context!, listen: false)
          .setUnAuthorize(true, update: false);
    }
  }

  @override
  void dispose() {
    _emailController!.dispose();
    _passwordController!.dispose();
    super.dispose();
  }

  String _tr(String arabic, String english) =>
      Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;

  void _warn(String? message) => showCustomSnackBarWidget(message, context,
      sanckBarType: SnackBarType.warning);

  Future<void> _submit(AuthController auth) async {
    final identity = LoginScreen.identity(_emailController!.text);
    final password = _passwordController!.text.trim();
    if (identity == null) {
      _warn(_tr('اكتب رقم موبايل أو إيميل صحيح',
          'Enter a valid mobile number or email'));
      return;
    }
    if (password.isEmpty) {
      _warn(getTranslated('enter_password', context));
      return;
    }
    // Any password the administration set is accepted (no length rule).
    final status = await auth.login(context,
        emailAddress: identity, password: password);
    if (status.response?.statusCode != 200) return;
    if (auth.isActiveRememberMe) {
      auth.saveUserNumberAndPassword(identity, password);
    } else {
      auth.clearUserEmailAndPassword();
    }
    if (auth.accountSuspended) {
      SuspendedAccountScreen.show(Get.context!);
      return;
    }
    Navigator.pushAndRemoveUntil(
        Get.context!,
        MaterialPageRoute(
            builder: (_) => const DashboardScreen(showWelcome: true)),
        (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final canRegister = Provider.of<SplashController>(context, listen: false)
            .configModel!
            .sellerRegistration ==
        "1";
    return _buildLoginConsumer(canRegister);
  }

  Consumer<AuthController> _buildLoginConsumer(bool canRegister) {
    return Consumer<AuthController>(
      builder: (context, auth, _) => AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPersonOutlineRoundedTextField(),
            const SizedBox(height: 12),
            _buildLockOutlineRoundedTextField(auth),
            const SizedBox(height: 4),
            _buildRememberMeRow(auth, context),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14))),
              onPressed: auth.isLoading ? null : () => _submit(auth),
              child: auth.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(getTranslated('login', context)!),
            ),
            if (canRegister) ...[
              const SizedBox(height: 12),
              TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const RegistrationScreen())),
                  child: Text(_tr('إنشاء حساب جديد', 'Create an account'))),
            ],
          ],
        ),
      ),
    );
  }

  TextField _buildPersonOutlineRoundedTextField() {
    return TextField(
      key: const ValueKey('login-identity'),
      controller: _emailController,
      focusNode: _emailFocus,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.username],
      onSubmitted: (_) => _passwordFocus.requestFocus(),
      decoration: InputDecoration(
        labelText:
            _tr('رقم الموبايل أو الإيميل', 'Mobile number or email'),
        prefixIcon: const Icon(Icons.person_outline_rounded),
      ),
    );
  }

  TextField _buildLockOutlineRoundedTextField(AuthController auth) {
    return TextField(
      key: const ValueKey('login-password'),
      controller: _passwordController,
      focusNode: _passwordFocus,
      obscureText: _hidePassword,
      autofillHints: const [AutofillHints.password],
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(auth),
      decoration: InputDecoration(
        labelText: _tr('كلمة المرور', 'Password'),
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _tr('إظهار كلمة المرور', 'Show password'),
          onPressed: () =>
              setState(() => _hidePassword = !_hidePassword),
          icon: Icon(_hidePassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined),
        ),
      ),
    );
  }

  Row _buildRememberMeRow(AuthController auth, BuildContext context) {
    return Row(children: [
      Checkbox(
          value: auth.isActiveRememberMe,
          onChanged: (_) => auth.toggleRememberMe()),
      Flexible(child: Text(getTranslated('remember_me', context)!)),
      const Spacer(),
      TextButton(
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const PasswordSupportScreen())),
          child: Text(getTranslated('forget_password', context)!)),
    ]);
  }
}
