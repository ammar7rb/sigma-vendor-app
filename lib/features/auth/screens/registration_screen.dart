import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/models/register_model.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/seller_registration_verification_screen.dart';
import 'package:sixvalley_vendor_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixvalley_vendor_app/features/auth/widgets/seller_auth_header.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/registration_policy_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/helper/email_checker.dart';
import 'package:sixvalley_vendor_app/helper/egypt_phone_helper.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  String tr(String key, String fallback) =>
      getTranslated(key, context) ?? fallback;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    auth.emptyRegistrationData();
    auth.setCountryDialCode('+20');
    auth.loadRequiredRegistrationPolicies();
  }

  final Map<String, String?> _errors = {};
  bool _hidePassword = true;
  bool _hideConfirm = true;

  String _t(String arabic, String english) =>
      Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;

  void _clear(String field) {
    if (_errors[field] != null) setState(() => _errors[field] = null);
  }

  void _submit(AuthController auth) {
    final phone = EgyptPhoneHelper.normalizeLocal(auth.phoneController.text);
    final email = auth.emailController.text.trim();
    final errors = <String, String?>{
      'email': email.isNotEmpty && EmailChecker.isNotValid(email)
          ? _t('بريد غير صحيح', 'Enter a valid email')
          : null,
      'phone': !EgyptPhoneHelper.isValidLocal(phone)
          ? _t('رقم موبايل مصري غير صحيح', 'Enter a valid Egyptian mobile')
          : null,
      'password': auth.passwordController.text.length < 6
          ? _t('6 أحرف على الأقل', 'At least 6 characters')
          : null,
      'confirm': auth.passwordController.text !=
              auth.confirmPasswordController.text
          ? _t('كلمتا المرور غير متطابقتين', 'Passwords do not match')
          : null,
    };
    setState(() => _errors
      ..clear()
      ..addAll(errors));
    if (!auth.registrationPoliciesLoaded) {
      _warning('registration_policies_loading', 'جاري تحميل السياسات');
    } else if (errors.values.any((e) => e != null)) {
      return;
    } else {
      final model = RegisterModel(
        phone: EgyptPhoneHelper.toInternational(phone),
        email: auth.emailController.text.trim(),
        password: auth.passwordController.text,
        confirmPassword: auth.confirmPasswordController.text,
        policyVersionIds: auth.requiredRegistrationPolicies
            .map((p) => int.tryParse(p['id'].toString()) ?? 0)
            .where((id) => id > 0)
            .toList(),
      );
      auth.registration(Get.context!, model).then((response) async {
        if (response.response?.statusCode == 200 && mounted) {
          dynamic raw = response.response!.data;
          if (raw is String) raw = jsonDecode(raw);
          final data = Map<String, dynamic>.from(raw as Map);
          final reference = '${data['registration_reference'] ?? ''}'.trim();
          if (reference.isEmpty) {
            _warning('registration_failed_try_again',
                'تم إنشاء الحساب لكن تعذر بدء التحقق. حاول تسجيل الدخول.');
            return;
          }
          await auth.saveRegistrationReference(reference);
          if (data['token'] is String) await auth.saveUserToken(data['token']);
          if (!mounted) return;
          final otpRequired =
              data['eligibility']?['verification']?['otp_required'] == true;
          if (!otpRequired) {
            Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
                (route) => false);
            return;
          }
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) => SellerRegistrationVerificationScreen(
                        registrationReference: reference,
                        mobileNumber: EgyptPhoneHelper.toInternational(phone),
                        otpRequired: otpRequired,
                        resendAfter: data['otp']?['resend_after'] as int? ?? 0,
                        supportTicketRequired: data['eligibility']
                                ?['verification']?['support_ticket_required'] ==
                            true,
                      )));
        }
      }).catchError((_) {
        if (mounted) {
          _warning('registration_failed_try_again',
              'تعذر إنشاء الحساب. راجع البيانات وحاول مرة أخرى.');
        }
      });
    }
  }

  void _warning(String key, String fallback) =>
      showCustomSnackBarWidget(tr(key, fallback), context,
          sanckBarType: SnackBarType.warning);

  List<Map<String, dynamic>> _displayPolicies(AuthController auth) {
    const policySlugs = {'terms-and-conditions'};
    final pages = context.read<SplashController>().defaultBusinessPages ?? [];
    final combined = pages
        .where((page) => policySlugs.contains(page.slug))
        .map((page) => <String, dynamic>{
              'title': page.title,
              'content': page.description,
              'version': '',
            })
        .toList();
    return [
      ...combined,
      ...auth.requiredRegistrationPolicies.where((policy) =>
          !combined.any((page) => page['title'] == policy['title'])),
    ];
  }

  // 0 = empty, 1..4 = weak to strong.
  int _strength(String value) {
    if (value.isEmpty) return 0;
    var level = 0;
    if (value.length >= 6) level++;
    if (value.length >= 8 && RegExp(r'[A-Za-z]').hasMatch(value) &&
        RegExp(r'\d').hasMatch(value)) {
      level++;
    }
    if (value.length >= 10 && RegExp(r'[A-Z]').hasMatch(value) &&
        RegExp(r'[a-z]').hasMatch(value)) {
      level++;
    }
    if (value.length >= 12 && RegExp(r'[^A-Za-z0-9]').hasMatch(value)) level++;
    return level < 1 ? 1 : level;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SellerAuthPage(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      child: Consumer<AuthController>(builder: (context, auth, _) {
        final phone = EgyptPhoneHelper.normalizeLocal(auth.phoneController.text);
        final phoneOk = EgyptPhoneHelper.isValidLocal(phone);
        final confirmOk = auth.confirmPasswordController.text.isNotEmpty &&
            auth.confirmPasswordController.text ==
                auth.passwordController.text;
        final level = _strength(auth.passwordController.text);
        final policies = _displayPolicies(auth);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SellerAuthHeader(
                        compact: true,
                        title: _t('إنشاء حساب تاجر', 'Create a vendor account'),
                        subtitle: ''),
                    const SizedBox(height: 22),
                    TextField(
                      key: const ValueKey('reg-email'),
                      controller: auth.emailController,
                      focusNode: auth.emailNode,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      onChanged: (_) => _clear('email'),
                      onSubmitted: (_) => auth.phoneNode.requestFocus(),
                      decoration: InputDecoration(
                        labelText: _t('البريد الإلكتروني (اختياري)',
                            'Email (optional)'),
                        errorText: _errors['email'],
                        prefixIcon: const Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const ValueKey('reg-phone'),
                      controller: auth.phoneController,
                      focusNode: auth.phoneNode,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.right,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      onChanged: (_) {
                        _clear('phone');
                        setState(() {});
                      },
                      onSubmitted: (_) => auth.passwordNode.requestFocus(),
                      decoration: InputDecoration(
                        labelText: _t('رقم الموبايل', 'Mobile number'),
                        hintText: '01xxxxxxxxx',
                        errorText: _errors['phone'],
                        prefixIcon: Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: 12, end: 6),
                          child: Center(
                            widthFactor: 1,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                  color: theme.primaryColor
                                      .withValues(alpha: .1),
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text('+20',
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                      color: theme.primaryColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                            ),
                          ),
                        ),
                        suffixIcon: phoneOk
                            ? const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF0E8F7E))
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const ValueKey('reg-password'),
                      controller: auth.passwordController,
                      focusNode: auth.passwordNode,
                      obscureText: _hidePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (v) {
                        _clear('password');
                        auth.validPassCheck(v);
                        setState(() {});
                      },
                      onSubmitted: (_) => auth.confirmPasswordNode.requestFocus(),
                      decoration: InputDecoration(
                        labelText: _t('كلمة المرور', 'Password'),
                        errorText: _errors['password'],
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _t('إظهار كلمة المرور', 'Show password'),
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(_hidePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                      child: Row(
                        children: List.generate(4, (i) {
                          const colors = [
                            Color(0xFFC0392B),
                            Color(0xFFD98B1F),
                            Color(0xFF5AA05A),
                            Color(0xFF0E8F7E),
                          ];
                          final on = i < level;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 4,
                              margin: EdgeInsetsDirectional.only(
                                  end: i == 3 ? 0 : 5),
                              decoration: BoxDecoration(
                                  color: on
                                      ? colors[level - 1]
                                      : theme.dividerColor,
                                  borderRadius: BorderRadius.circular(4)),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const ValueKey('reg-confirm'),
                      controller: auth.confirmPasswordController,
                      focusNode: auth.confirmPasswordNode,
                      obscureText: _hideConfirm,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) {
                        _clear('confirm');
                        setState(() {});
                      },
                      onSubmitted: (_) => _submit(auth),
                      decoration: InputDecoration(
                        labelText: _t('تأكيد كلمة المرور', 'Confirm password'),
                        errorText: _errors['confirm'],
                        prefixIcon: const Icon(Icons.lock_reset_rounded),
                        suffixIcon: confirmOk
                            ? const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF0E8F7E))
                            : IconButton(
                                tooltip: _t('إظهار كلمة المرور', 'Show password'),
                                onPressed: () => setState(
                                    () => _hideConfirm = !_hideConfirm),
                                icon: Icon(_hideConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (policies.isNotEmpty)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(_t('بإنشاء الحساب توافق على',
                              'By creating an account you accept'),
                              style: theme.textTheme.bodySmall),
                          for (final policy in policies)
                            Semantics(
                              button: true,
                              link: true,
                              label: '${policy['title']}',
                              child: InkWell(
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            RegistrationPolicyScreen(
                                              title: '${policy['title'] ?? ''}',
                                              content:
                                                  '${policy['content'] ?? ''}',
                                              version:
                                                  '${policy['version'] ?? ''}',
                                            ))),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 6, horizontal: 2),
                                  child: Text('${policy['title'] ?? ''}',
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          color: theme.primaryColor,
                                          fontWeight: FontWeight.w700,
                                          decoration:
                                              TextDecoration.underline)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                      onPressed: auth.isLoading || !auth.registrationPoliciesLoaded
                          ? null
                          : () => _submit(auth),
                      child: auth.isLoading || !auth.registrationPoliciesLoaded
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_t('إنشاء الحساب', 'Create account'),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: Text(_t('لديك حساب؟ تسجيل الدخول',
                            'Have an account? Sign in'))),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
