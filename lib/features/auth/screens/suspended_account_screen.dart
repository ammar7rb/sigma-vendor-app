import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/auth_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_inbox_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_support_chat_screen.dart';

/// Same as the website: a suspended vendor stays signed in, but can only
/// message the administration until the account is reactivated.
class SuspendedAccountScreen extends StatelessWidget {
  const SuspendedAccountScreen({super.key});

  static bool _open = false;

  /// Opens the screen once, from anywhere (e.g. an API answer "account_suspended").
  static void show(BuildContext context) {
    if (_open) return;
    _open = true;
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const SuspendedAccountScreen()),
            (route) => false)
        .whenComplete(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(color: Color(0xFFFDF1DC), shape: BoxShape.circle),
                  child: const Icon(Icons.pause_circle_outline_rounded, size: 38, color: Color(0xFF9A5B06)),
                ),
                const SizedBox(height: 18),
                Text('حسابك موقوف مؤقتًا',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text('الإدارة وقفت الحساب مؤقتًا. تقدر تراسل الدعم وتعرف السبب، وأول ما الحساب يرجع هتقدر تستخدمه عادي.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant, height: 1.7)),
                const SizedBox(height: 26),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const VendorSupportChatScreen(title: 'الدعم الفني'))),
                    icon: const Icon(Icons.support_agent_rounded),
                    label: const Text('راسل الإدارة'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const VendorInboxScreen(suspended: true))),
                    icon: const Icon(Icons.notifications_outlined),
                    label: const Text('الإشعارات'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () async {
                      await Provider.of<AuthController>(context, listen: false).clearSharedData();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const AuthScreen()), (route) => false);
                    },
                    child: const Text('تسجيل الخروج'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
