import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_motion.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/product/screens/product_list_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_inbox_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_finance_screen.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

/// Home blocks: orders, wallet, package, then notifications and messages.
class SellerDashboardOverviewWidget extends StatelessWidget {
  final VoidCallback? onOrders;
  const SellerDashboardOverviewWidget({super.key, this.onOrders});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: VendorWorkspace.instance,
      builder: (context, _) =>
          Consumer<WalletController>(builder: (context, wallet, child) {
            final data = wallet.dashboardOverview;
            final account = data?['account_overview'] as Map? ?? {};
            final balances = account['balances'] as Map? ?? {};
            final subscription = account['subscription'] as Map? ?? {};
            final capacity = account['capacity'] as Map? ?? {};
            final sales = data?['sales'] as Map? ?? {};
            final workspace = VendorWorkspace.instance;
            final newOrders = workspace.counts['order_notifications'] ?? 0;
            String tr(String key) => getTranslated(key, context) ?? key;
            final arabic = Localizations.localeOf(context).languageCode == 'ar';
            String label(String ar, String en) => arabic ? ar : en;
            String money(String bucket) => balances[bucket] is num
                ? PriceConverter.convertPrice(
                    context, (balances[bucket] as num).toDouble())
                : '—';
            void open(Widget screen) => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => screen))
                    .then((_) {
                  if (context.mounted) {
                    context
                        .read<WalletController>()
                        .getSellerDashboardOverview();
                  }
                });
            return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (wallet.overviewLoading)
                        LinearProgressIndicator(
                            semanticsLabel: tr('phase5_loading')),
                      if (wallet.overviewFailed)
                        TextButton.icon(
                            onPressed: wallet.getSellerDashboardOverview,
                            icon: const Icon(Icons.refresh),
                            label: Text(tr('phase5_retry'))),
                      FadeSlideIn(
                          index: 0,
                          child: _Block(
                              color: const Color(0xFFEF6C00),
                              highlight: newOrders > 0,
                              children: [
                                _Cell(
                                    icon: Icons.shopping_bag_outlined,
                                    label: tr('orders'),
                                    value:
                                        '${sales['received_orders_count'] ?? '—'}',
                                    trailing: newOrders > 0
                                        ? _Pill(label('$newOrders طلب جديد',
                                            '$newOrders new'))
                                        : null,
                                    onTap: onOrders),
                              ])),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                          index: 1,
                          child: _Block(color: AppDesign.success, children: [
                            _Cell(
                                icon: Icons.sell_outlined,
                                label: label('رصيد المبيعات', 'Sales balance'),
                                value: money('available'),
                                onTap: () => open(const SellerFinanceScreen())),
                            _Cell(
                                icon: Icons.payments_outlined,
                                label:
                                    label('رصيد المدفوعات', 'Payments balance'),
                                value: money('operating'),
                                onTap: () => open(const SellerFinanceScreen(
                                    initialSection: 'operating'))),
                          ])),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                          index: 2,
                          child:
                              _Block(color: const Color(0xFF7C4DFF), children: [
                            _Cell(
                                icon: Icons.workspace_premium_outlined,
                                label: tr('phase5_current_package'),
                                value:
                                    '${subscription['package_name'] ?? tr('phase5_no_package')}',
                                onTap: () => open(const SellerPackageScreen())),
                            _Cell(
                                icon: Icons.grid_view_outlined,
                                label:
                                    label('المساحات المستخدمة', 'Used spaces'),
                                value: capacity['total'] == null
                                    ? '—'
                                    : label(
                                        '${capacity['used'] ?? 0} من ${capacity['total']}',
                                        '${capacity['used'] ?? 0} of ${capacity['total']}'),
                                onTap: () => open(const ProductListMenuScreen(
                                    showAdvertisingSlots: true))),
                          ])),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _Block(color: AppDesign.danger, children: [
                          _Cell(
                              icon: Icons.notifications_outlined,
                              label: tr('notification'),
                              trailing: workspace.generalNotifications > 0
                                  ? _Pill('${workspace.generalNotifications}')
                                  : null,
                              onTap: () => open(const VendorInboxScreen(
                                  messages: false, ordersOnly: false))),
                        ])),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _Block(
                                color: const Color(0xFF0288D1),
                                children: [
                              _Cell(
                                  icon: Icons.mail_outline,
                                  label: label('رسائل الإدارة', 'Messages'),
                                  trailing: (workspace.counts['messages'] ??
                                              0) >
                                          0
                                      ? _Pill('${workspace.counts['messages']}')
                                      : null,
                                  onTap: () => open(const VendorInboxScreen(
                                      messages: true, ordersOnly: false))),
                            ])),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                            child: FilledButton.icon(
                                onPressed: () => open(
                                    const AddProductTabView(fromHome: true)),
                                icon: const Icon(Icons.add, size: 18),
                                label: Text(tr('add_new_product')))),
                        const SizedBox(width: 8),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: () =>
                                    open(const ProductListMenuScreen()),
                                icon: const Icon(Icons.inventory_2_outlined,
                                    size: 18),
                                label: Text(tr('products')))),
                      ]),
                    ]));
          }));
}

/// A tinted block; several cells share it with a divider between them.
class _Block extends StatelessWidget {
  final Color color;
  final bool highlight;
  final List<_Cell> children;
  const _Block(
      {required this.color, required this.children, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: color.withValues(alpha: dark ? .18 : .09),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color:
                  highlight ? AppDesign.danger : color.withValues(alpha: .35),
              width: highlight ? 2 : 1)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 76),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, cell) in children.indexed) ...[
              if (index > 0)
                VerticalDivider(
                    width: 1,
                    indent: 12,
                    endIndent: 12,
                    color: color.withValues(alpha: .35)),
              Expanded(child: _tinted(cell)),
            ]
          ]),
        ),
      ),
    );
  }

  Widget _tinted(_Cell cell) =>
      IconTheme.merge(data: IconThemeData(color: color), child: cell);
}

class _Cell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _Cell(
      {required this.icon,
      required this.label,
      this.value,
      this.trailing,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          Icon(icon, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: value == null
                          ? theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)
                          : theme.textTheme.bodySmall),
                  if (value != null)
                    Text(value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                ]),
          ),
          if (trailing != null) trailing!,
        ]),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          color: AppDesign.danger, borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)));
}
