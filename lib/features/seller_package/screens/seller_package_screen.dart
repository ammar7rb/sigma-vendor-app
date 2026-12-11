import 'package:sixvalley_vendor_app/features/seller_package/widgets/seller_package_plan_card.dart';

import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_extra_ads_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_payment_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';

class SellerPackageScreen extends StatefulWidget {
  const SellerPackageScreen({super.key});
  @override
  State<SellerPackageScreen> createState() => _SellerPackageScreenState();
}

class _SellerPackageScreenState extends State<SellerPackageScreen> {
  SellerPackageOverviewModel? overview;
  Map<String, dynamic>? summary;
  bool loading = true;
  String? error;
  String? transitionEndsAt;
  bool autoRenewalAvailable = false;
  bool autoRenewalEnabled = false;
  bool enabling = false;
  bool get arabic => Localizations.localeOf(context).languageCode == 'ar';
  String label(String ar, String en) => arabic ? ar : en;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final client = VendorWorkspace.instance.client;
      final response = await client.get('/api/v3/seller/packages');
      final data = Map<String, dynamic>.from(response.data as Map);
      if (!mounted) return;
      setState(() {
        overview = SellerPackageOverviewModel.fromJson(data);
        summary = Map<String, dynamic>.from(data['subscription'] as Map);
        transitionEndsAt = data['transition_ends_at']?.toString();
        autoRenewalAvailable = data['auto_renewal_available'] == true;
        autoRenewalEnabled = data['auto_renewal_enabled'] == true;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// The server renews only after the vendor approves the current price.
  Future<void> enableAutoRenewal(Map active, double price) async {
    final approved = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(label('التجديد التلقائي', 'Auto renewal')),
                content: Text(label(
                    'خصم ${financeMoney(context, price)} من رصيد المدفوعات عند انتهاء الباقة',
                    '${financeMoney(context, price)} is charged to payments balance at expiry')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: Text(label('رجوع', 'Back'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(label('تفعيل', 'Enable'))),
                ]));
    if (approved != true || !mounted) return;
    setState(() => enabling = true);
    try {
      await VendorWorkspace.instance.client.post(
          '/api/v3/seller/packages/auto-renewal',
          data: {'subscription_id': active['id'], 'expected_price': price});
      await load();
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => enabling = false);
    }
  }

  Future<void> buyExtra(Map active) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SellerExtraAdsScreen(
                subscription: Map<String, dynamic>.from(active),
                overview: overview!)));
    if (mounted) await load();
  }

  static const packageColor = Color(0xFF7C4DFF);
  static const planStyles = [
    (Color(0xFF0288D1), Icons.star_outline_rounded),
    (Color(0xFFEF6C00), Icons.rocket_launch_outlined),
    (Color(0xFF00897B), Icons.diamond_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final active = summary?['active'] as Map?;
    final pending = summary?['pending'] as Map?;
    final scheduled = summary?['scheduled'] as List? ?? [];
    final totalAds = num.tryParse('${active?['product_limit'] ?? ''}');
    final baseAds = num.tryParse('${active?['base_product_limit'] ?? ''}');
    final extras = totalAds == null || baseAds == null
        ? null
        : (totalAds > baseAds ? totalAds - baseAds : 0);
    final plans = overview?.packages ?? <SellerPackagePlan>[];
    final currentPrice = plans
        .where((plan) => plan.id == active?['package_id'])
        .map((plan) => plan.packagePrice)
        .firstOrNull;
    final activePrice = active == null
        ? null
        : currentPrice ??
            double.tryParse('${active['paid_package_price']}') ??
            0;
    return Scaffold(
        appBar: VendorFinanceAppBar(title: label('الباقات', 'Packages')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (error != null) ...[
                    Text(error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                    TextButton(
                        onPressed: load,
                        child: Text(label('إعادة المحاولة', 'Retry')))
                  ],
                  VendorTintCard(
                      color: packageColor,
                      child: Column(children: [
                        VendorBlockCell(
                            icon: Icons.workspace_premium_outlined,
                            label: active?['expires_at'] == null
                                ? label('باقتك', 'Your package')
                                : '${label('تنتهي', 'Expires')} ${financeDate(context, active!['expires_at'])}',
                            value: active == null
                                ? label('غير مشترك', 'Not subscribed')
                                : '${active['package_name']}'),
                        if (active != null) ...[
                          Divider(
                              height: 1,
                              indent: 12,
                              endIndent: 12,
                              color: packageColor.withValues(alpha: .35)),
                          IntrinsicHeight(
                              child: Row(children: [
                            Expanded(
                                child: VendorBlockCell(
                                    icon: Icons.grid_view_outlined,
                                    label: label(
                                        'الإعلانات المتبقية', 'Remaining ads'),
                                    value:
                                        '${active['remaining_product_limit'] ?? (active['product_publishing_unlimited'] == true ? label('غير محدودة', 'Unlimited') : '—')}')),
                            Expanded(
                                child: VendorBlockCell(
                                    icon: Icons.library_add_outlined,
                                    label: label('الإضافية', 'Extras'),
                                    value: '${extras ?? '—'}')),
                          ])),
                        ],
                      ])),
                  if (pending != null)
                    notice(
                        Icons.hourglass_top_rounded,
                        summary?['pending_review'] == true ||
                                pending['status'] == 'pending_review'
                            ? label('المعاملة قيد المراجعة',
                                'Transaction under review')
                            : label('بانتظار إتمام الدفع', 'Awaiting payment'),
                        '${pending['package_name']}'),
                  for (final next in scheduled)
                    notice(
                        Icons.event_available_outlined,
                        label('الدورة القادمة مدفوعة', 'Next cycle is paid'),
                        '${next['package_name']} — ${financeDate(context, next['starts_at'])}'),
                  if (active != null) ...[
                    const SizedBox(height: 10),
                    VendorTintCard(
                        color: const Color(0xFF00897B),
                        child: SwitchListTile(
                            secondary: const Icon(Icons.autorenew_rounded,
                                color: Color(0xFF00897B)),
                            title: Text(
                                label('التجديد التلقائي', 'Auto renewal'),
                                style: Theme.of(context).textTheme.titleSmall),
                            subtitle: autoRenewalEnabled
                                ? Text(label('لإيقافه تواصل مع الإدارة',
                                    'Contact support to stop it'))
                                : autoRenewalAvailable
                                    ? null
                                    : Text(label(
                                        'غير متاح حاليًا', 'Not available')),
                            value: autoRenewalEnabled,
                            // There is no vendor endpoint to switch it off.
                            onChanged: autoRenewalEnabled ||
                                    !autoRenewalAvailable ||
                                    enabling ||
                                    currentPrice == null
                                ? null
                                : (_) =>
                                    enableAutoRenewal(active, currentPrice))),
                    const SizedBox(height: 10),
                    VendorTintCard(
                        color: const Color(0xFFEF6C00),
                        child: VendorBlockCell(
                            icon: Icons.add_box_outlined,
                            label: label(
                                'شراء مساحة إضافية', 'Buy extra space'),
                            trailing:
                                const Icon(Icons.chevron_right_rounded),
                            onTap: () => buyExtra(active))),
                  ],
                  const SizedBox(height: 16),
                  Text(label('الباقات المتاحة', 'Available packages'),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  for (final (index, plan) in plans.indexed)
                    SellerPackagePlanCard(
                      plan: plan,
                      current: active?['package_id'] == plan.id,
                      selected: pending?['package_id'] == plan.id,
                      activePrice: activePrice,
                      color: planStyles[index % planStyles.length].$1,
                      icon: planStyles[index % planStyles.length].$2,
                      onSubscribe: summary?['pending_review'] == true
                          ? null
                          : () async {
                              await showSellerPackagePaymentDialog(context,
                                  plan: plan, overview: overview!);
                              if (mounted) await load();
                            },
                    ),
                ])));
  }

  Widget notice(IconData icon, String title, String detail) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: VendorTintCard(
          color: const Color(0xFFB26A00),
          child: VendorBlockCell(icon: icon, label: title, value: detail)));
}
