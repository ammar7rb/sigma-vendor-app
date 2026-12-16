import 'dart:ui';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_balance_funding_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

/// Packages are paid from the payments balance only. InstaPay / e-wallet
/// transfers top up that balance first (SellerBalanceFundingScreen).
class SellerPackagePaymentScreen extends StatefulWidget {
  final SellerPackagePlan plan;
  final SellerPackageOverviewModel overview;
  final bool embedded;
  const SellerPackagePaymentScreen(
      {super.key,
      required this.plan,
      required this.overview,
      this.embedded = false});
  @override
  State<SellerPackagePaymentScreen> createState() => _PackagePaymentState();
}

class _PackagePaymentState extends State<SellerPackagePaymentScreen> {
  final String requestKey = withdrawalRequestKey();
  bool loading = false;
  String? error;
  double? balance;
  String tr(String ar, String en) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r =
          await VendorWorkspace.instance.client.get('/api/v3/seller/balance');
      if (mounted) {
        setState(() {
          error = null;
          balance =
              double.tryParse('${r.data['financial_summary']['operating']}');
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    }
  }

  Future<void> purchase() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await VendorWorkspace.instance.client
          .post(AppConstants.sellerPackagePayUri, data: {
        'package_id': widget.plan.id,
        'expected_package_price': widget.plan.packagePrice,
        'payment_method': 'operating_balance',
        'payment_platform': 'vendor_app',
        'request_key': requestKey
      });
      await VendorWorkspace.instance.refresh();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> topUp() async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                const SellerBalanceFundingScreen(walletTarget: 'operating')));
    // A confirmed top-up raises the balance; re-read it when the vendor returns.
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.plan.packagePrice;
    final enough = balance != null && balance! >= price;
    final shortfall = balance == null ? null : (price - balance!).clamp(0.0, double.infinity);
    final body = _buildPlanListView(context, price, enough, shortfall);
    return PopScope(
        canPop: !loading,
        child: widget.embedded
            ? body
            : Scaffold(
                appBar: VendorFinanceAppBar(title: tr('الدفع', 'Payment')),
                body: body));
  }

  ListView _buildPlanListView(BuildContext context, double price, bool enough, double? shortfall) {
    return ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.all(20),
    children: [
      _buildPlanRow(context),
      const SizedBox(height: 12),
      _PackageAmountCard(plan: widget.plan),
      const SizedBox(height: 16),
      _BalanceReceipt(balance: balance, price: price),
      if (error != null) ...[
        const SizedBox(height: 12),
        Text(error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
      if (balance != null && !enough) ...[
        const SizedBox(height: 16),
        Text(
            tr(
                '1. اشحن رصيد المدفوعات بمبلغ ${financeMoney(context, shortfall)} على الأقل عن طريق إنستا باي أو المحفظة الإلكترونية.\n2. بعد تأكيد الشحن ارجع هنا وادفع الباقة من الرصيد.',
                '1. Top up your payments balance by at least ${financeMoney(context, shortfall)} via InstaPay or e-wallet.\n2. Once the top-up is confirmed, come back and pay from the balance.'),
            style: const TextStyle(height: 1.8)),
      ],
      const SizedBox(height: 20),
      _buildAddCardOutlinedSizedBox(enough, context, price),
      if (enough) ...[
        const SizedBox(height: 10),
        Text(
            tr('يتم خصم المبلغ وتفعيل الباقة فورًا.',
                'The amount is deducted and the package activates immediately.'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
      ],
    ]);
  }

  Row _buildPlanRow(BuildContext context) {
    return Row(children: [
      Expanded(
          child: Text(
              tr('الاشتراك في ${widget.plan.name}',
                  'Subscribe to ${widget.plan.name}'),
              style: Theme.of(context).textTheme.titleLarge)),
      IconButton(
          tooltip: tr('إغلاق', 'Close'),
          onPressed: loading ? null : () => Navigator.pop(context),
          icon: const Icon(Icons.close)),
    ]);
  }

  SizedBox _buildAddCardOutlinedSizedBox(bool enough, BuildContext context, double price) {
    return SizedBox(
      height: 52,
      child: balance == null
          ? const Center(child: CircularProgressIndicator())
          : enough
              ? FilledButton(
                  onPressed: loading ? null : purchase,
                  child: Text(loading
                      ? tr('جارٍ الدفع…', 'Paying…')
                      : tr(
                          'ادفع ${financeMoney(context, price)} من رصيد المدفوعات',
                          'Pay ${financeMoney(context, price)} from payments balance')))
              : FilledButton.icon(
                  onPressed: loading ? null : topUp,
                  icon: const Icon(Icons.add_card_outlined),
                  label: Text(
                      tr('شحن رصيد المدفوعات', 'Top up payments balance'))),
    );
  }
}

Future<void> showSellerPackagePaymentDialog(BuildContext context,
    {required SellerPackagePlan plan,
    required SellerPackageOverviewModel overview}) async {
  await showGeneralDialog<Object>(
    context: context,
    barrierDismissible: false,
    barrierLabel: Localizations.localeOf(context).languageCode == 'ar'
        ? 'الدفع'
        : 'Payment',
    barrierColor: Colors.black.withValues(alpha: .45),
    pageBuilder: (context, animation, secondaryAnimation) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * .86 -
                  MediaQuery.viewInsetsOf(context).bottom),
          child: SellerPackagePaymentScreen(
              plan: plan, overview: overview, embedded: true),
        ),
      ),
    ),
  );
}

class _PackageAmountCard extends StatelessWidget {
  final SellerPackagePlan plan;

  const _PackageAmountCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: Theme.of(context).hintColor.withValues(alpha: .25)),
      ),
      child: Row(children: [
        const Icon(Icons.inventory_2_outlined),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(child: Text(plan.name, style: titilliumSemiBold)),
        Text(financeMoney(context, plan.packagePrice),
            style:
                titilliumSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
      ]),
    );
  }
}

class _BalanceReceipt extends StatelessWidget {
  final double? balance;
  final double price;
  const _BalanceReceipt({required this.balance, required this.price});
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final enough = balance != null && balance! >= price;
    Widget line(String label, String value, {Color? color, Color? background}) =>
        Container(
            color: background,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Expanded(child: Text(label)),
              const SizedBox(width: 12),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: color == null ? 15 : 17,
                      color: color))
            ]));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        line(ar ? 'رصيد المدفوعات الحالي' : 'Current payments balance',
            balance == null ? '—' : financeMoney(context, balance)),
        if (balance != null)
          enough
              ? line(ar ? 'الرصيد بعد الدفع' : 'Balance after payment',
                  financeMoney(context, balance! - price),
                  color: const Color(0xFF1A428A),
                  background: const Color(0x141A428A))
              : line(ar ? 'المبلغ الناقص' : 'Amount missing',
                  financeMoney(context, price - balance!),
                  color: const Color(0xFFC2410C),
                  background: const Color(0x14C2410C)),
      ]),
    );
  }
}
