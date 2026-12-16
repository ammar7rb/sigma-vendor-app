import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/password_support_screen.dart';
import 'package:sixvalley_vendor_app/features/auth/widgets/seller_auth_header.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';

/// «نسيت كلمة السر؟» — same page as the website: the medical supplies and laptop
/// picture, one line, and two actions (contact support, back to login).
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return _buildSingleChildScrollViewSellerAuthPage(primary, context);
  }

  SellerAuthPage _buildSingleChildScrollViewSellerAuthPage(Color primary, BuildContext context) {
    return SellerAuthPage(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(children: [
              const SellerAuthHeader(title: 'نسيت كلمة السر؟', subtitle: ''),
              const SizedBox(height: 20),
              _buildLaptopMacRoundedAspectRatio(primary),
              const SizedBox(height: 18),
              Text('تحكّم في مشترياتك بذكاء ونمِّ أعمالك',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: primary, fontWeight: FontWeight.w700, height: 1.5)),
              const SizedBox(height: 24),
              CustomButtonWidget(
                  borderRadius: 14,
                  btnTxt: 'تواصل مع الدعم',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const PasswordSupportScreen()))),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('العودة لتسجيل الدخول')),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  AspectRatio _buildLaptopMacRoundedAspectRatio(Color primary) {
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Container(
        decoration: BoxDecoration(
            color: primary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          PositionedDirectional(
              top: 14,
              start: 18,
              child: Icon(Icons.laptop_mac_rounded,
                  size: 120, color: primary.withValues(alpha: .85))),
          PositionedDirectional(
              bottom: 0,
              end: 0,
              width: 300,
              child: Image.asset(Images.sigmaMedicalSupplies,
                  fit: BoxFit.contain)),
        ]),
      ),
    );
  }
}
