import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/product/screens/product_list_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_finance_screen.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_motion.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

/// Shared by the profile and home. Content height follows text scaling.
class VendorAccountOverview extends StatelessWidget {
  const VendorAccountOverview({super.key});

  @override
  Widget build(BuildContext context) => Consumer<WalletController>(
      builder: (context, wallet, _) => VendorAccountOverviewContent(
          data: _asMap(wallet.dashboardOverview?['account_overview']),
          loading: wallet.overviewLoading,
          failed: wallet.overviewFailed,
          onRetry: wallet.getSellerDashboardOverview));
}

class VendorAccountOverviewContent extends StatelessWidget {
  final Map? data;
  final bool loading, failed;
  final VoidCallback onRetry;
  final void Function(String)? onNavigate;
  const VendorAccountOverviewContent(
      {super.key,
      this.data,
      this.loading = false,
      this.failed = false,
      required this.onRetry,
      this.onNavigate});

  @override
  Widget build(BuildContext context) {
    String tr(String key) => getTranslated(key, context) ?? key;
    final subscription = _asMap(data?['subscription']) ?? {};
    final balances = _asMap(data?['balances']) ?? {};
    final capacity = _asMap(data?['capacity']) ?? {};
    String count(String key) => '${capacity[key] ?? '—'}';
    String money(String bucket) => balances[bucket] is num
        ? PriceConverter.convertPrice(
            context, (balances[bucket] as num).toDouble())
        : '—';
    final expiry = DateTime.tryParse('${subscription['expires_at']}');
    final date = expiry == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(expiry.toLocal());
    final cards = _buildCards(context, subscription, tr, count, money, date);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (loading) ...[
        LinearProgressIndicator(semanticsLabel: tr('phase5_loading')),
        const SizedBox(height: 8)
      ],
      if (failed || (!loading && data == null)) ..._buildFailure(context, tr),
      if (data != null)
        _buildCardsLayoutBuilder(cards),
    ]);
  }

  List<Widget> _buildFailure(
      BuildContext context, String Function(String) tr) {
    return [
      Text(tr(data == null ? 'phase5_load_failed' : 'phase5_stale'),
          style: TextStyle(color: Theme.of(context).colorScheme.error)),
      Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
              onPressed: loading ? null : onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(tr('phase5_retry')))),
    ];
  }

  List<Widget> _buildCards(BuildContext context, Map subscription,
      String Function(String) tr, String Function(String) count,
      String Function(String) money, String? date) {
    return [
      _OverviewTile(
          icon: Icons.workspace_premium_outlined,
          label: tr('phase5_current_package'),
          value: '${subscription['package_name'] ?? tr('phase5_no_package')}',
          detail: date != null
              ? '${tr('phase5_expires')} $date'
              : tr('phase5_status_${subscription['status'] ?? 'none'}'),
          accent: const Color(0xFF7C4DFF),
          onTap: () => _open(context, 'subscriptions')),
      _OverviewTile(
          icon: Icons.account_balance_wallet_outlined,
          label: tr('finance_my_wallet'),
          value: money('available'),
          accent: AppDesign.success,
          onTap: () => _open(context, 'wallet')),
      _OverviewTile(
          icon: Icons.payments_outlined,
          label: tr('phase5_payments'),
          value: money('operating'),
          accent: AppDesign.primary,
          onTap: () => _open(context, 'payments')),
      _OverviewTile(
          icon: Icons.grid_view_outlined,
          label: tr('phase5_spaces'),
          value: '\u2066${count('used')} / ${count('total')}\u2069',
          detail: '${tr('phase5_available')}: ${count('available')}',
          accent: const Color(0xFF0288D1),
          onTap: () => _open(context, 'spaces')),
    ];
  }

  void _open(BuildContext context, String destination) {
    if (onNavigate != null) {
      onNavigate!(destination);
      return;
    }
    final Widget screen = switch (destination) {
      'subscriptions' => const SellerPackageScreen(),
      'spaces' => const ProductListMenuScreen(showAdvertisingSlots: true),
      'payments' => const SellerFinanceScreen(initialSection: 'operating'),
      _ => const SellerFinanceScreen(),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      if (context.mounted) {
        context.read<WalletController>().getSellerDashboardOverview();
      }
    });
  }

  LayoutBuilder _buildCardsLayoutBuilder(List<Widget> cards) {
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = scale >= 1.5
          ? 1
          : constraints.maxWidth >= 900
              ? 4
              : 2;
      return Column(children: [
        for (var row = 0; row < cards.length; row += columns)
          Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : 8),
              child: IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    for (var i = row; i < row + columns; i++) ...[
                      if (i != row) const SizedBox(width: 8),
                      Expanded(
                          child: FadeSlideIn(index: i, child: cards[i])),
                    ]
                  ]))),
      ]);
    });
  }
}

class _OverviewTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final String? detail;
  final VoidCallback onTap;
  final Color accent;
  const _OverviewTile(
      {required this.icon,
      required this.label,
      required this.value,
      this.detail,
      required this.onTap,
      this.accent = AppDesign.primary});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PressableScale(
      onTap: onTap,
      pressedScale: .97,
      semanticLabel: '$label $value',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: accent, size: 18),
            const SizedBox(width: 6),
            Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.hintColor))),
          ]),
          const SizedBox(height: 6),
          Text(value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          if (detail != null)
            Text(detail!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

Map? _asMap(Object? value) => value is Map ? value : null;
