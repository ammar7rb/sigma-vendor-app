import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_motion.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/product/screens/product_list_screen.dart';
import 'package:sixvalley_vendor_app/features/product/screens/vendor_products_screen.dart';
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
      builder: (context, _) => Consumer<WalletController>(
          builder: (context, wallet, child) =>
              _DashboardOverview(wallet: wallet, onOrders: onOrders)));
}

class _DashboardOverview extends StatelessWidget {
  final WalletController wallet;
  final VoidCallback? onOrders;
  const _DashboardOverview({required this.wallet, this.onOrders});

  @override
  Widget build(BuildContext context) {
    final data = wallet.dashboardOverview;
    final account = _asMap(data?['account_overview']) ?? {};
    final balances = _asMap(account['balances']) ?? {};
    final subscription = _asMap(account['subscription']) ?? {};
    final capacity = _asMap(account['capacity']) ?? {};
    final sales = _asMap(data?['sales']) ?? {};
    final workspace = VendorWorkspace.instance;
    final newOrders = workspace.counts['order_notifications'] ?? 0;
    return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wallet.overviewLoading)
                LinearProgressIndicator(
                    semanticsLabel: _tr(context, 'phase5_loading')),
              if (wallet.overviewFailed)
                TextButton.icon(
                    onPressed: wallet.getSellerDashboardOverview,
                    icon: const Icon(Icons.refresh),
                    label: Text(_tr(context, 'phase5_retry'))),
              _ordersBlock(context, sales, newOrders),
              const SizedBox(height: 10),
              _balancesBlock(context, balances),
              const SizedBox(height: 10),
              _packageBlock(context, subscription, capacity),
              const SizedBox(height: 10),
              _inboxRow(context, workspace),
              const SizedBox(height: 12),
              _actionsRow(context),
            ]));
  }

  String _tr(BuildContext context, String key) =>
      getTranslated(key, context) ?? key;

  String _label(BuildContext context, String ar, String en) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  void _open(BuildContext context, Widget screen) => Navigator.push(
          context, MaterialPageRoute(builder: (_) => screen)).then((_) {
        if (context.mounted) {
          context.read<WalletController>().getSellerDashboardOverview();
        }
      });

  Widget _ordersBlock(
      BuildContext context, Map sales, int newOrders) {
    return FadeSlideIn(
        index: 0,
        child: VendorBlock(
            color: const Color(0xFFEF6C00),
            highlight: newOrders > 0,
            children: [
              VendorBlockCell(
                  icon: Icons.shopping_bag_outlined,
                  label: _tr(context, 'orders'),
                  value: '${sales['received_orders_count'] ?? '—'}',
                  trailing: newOrders > 0
                      ? _Pill(_label(context, '$newOrders طلب جديد',
                          '$newOrders new'))
                      : null,
                  onTap: onOrders),
            ]));
  }

  Widget _balancesBlock(BuildContext context, Map balances) {
    String money(String bucket) => balances[bucket] is num
        ? PriceConverter.convertPrice(
            context, (balances[bucket] as num).toDouble())
        : '—';
    return FadeSlideIn(
        index: 1,
        child: VendorBlock(color: AppDesign.success, children: [
          VendorBlockCell(
              icon: Icons.sell_outlined,
              label: _label(context, 'رصيد المبيعات', 'Sales balance'),
              value: money('available'),
              onTap: () => _open(context, const SellerFinanceScreen())),
          VendorBlockCell(
              icon: Icons.payments_outlined,
              label: _label(context, 'رصيد المدفوعات', 'Payments balance'),
              value: money('operating'),
              onTap: () => _open(context,
                  const SellerFinanceScreen(initialSection: 'operating'))),
        ]));
  }

  Widget _packageBlock(
      BuildContext context, Map subscription, Map capacity) {
    return FadeSlideIn(
        index: 2,
        child: VendorBlock(color: const Color(0xFF7C4DFF), children: [
          VendorBlockCell(
              icon: Icons.workspace_premium_outlined,
              label: _tr(context, 'phase5_current_package'),
              value:
                  '${subscription['package_name'] ?? _tr(context, 'phase5_no_package')}',
              onTap: () => _open(context, const SellerPackageScreen())),
          VendorBlockCell(
              icon: Icons.grid_view_outlined,
              label: _label(context, 'المساحات المستخدمة', 'Used spaces'),
              value: capacity['total'] == null
                  ? '—'
                  : _label(
                      context,
                      '${capacity['used'] ?? 0} من ${capacity['total']}',
                      '${capacity['used'] ?? 0} of ${capacity['total']}'),
              onTap: () => _open(
                  context,
                  const ProductListMenuScreen(
                      showAdvertisingSlots: true))),
        ]));
  }

  Widget _inboxRow(BuildContext context, VendorWorkspace workspace) {
    return Row(children: [
      Expanded(
          child: VendorBlock(color: AppDesign.danger, children: [
        VendorBlockCell(
            icon: Icons.notifications_outlined,
            label: _tr(context, 'notification'),
            trailing: workspace.generalNotifications > 0
                ? _Pill('${workspace.generalNotifications}')
                : null,
            onTap: () => _open(context,
                const VendorInboxScreen(messages: false, ordersOnly: false))),
      ])),
      const SizedBox(width: 10),
      Expanded(
          child: VendorBlock(
              color: const Color(0xFF0288D1),
              children: [
            VendorBlockCell(
                icon: Icons.mail_outline,
                label: _label(context, 'رسائل الإدارة', 'Messages'),
                trailing: (workspace.counts['messages'] ?? 0) > 0
                    ? _Pill('${workspace.counts['messages']}')
                    : null,
                onTap: () => _open(context,
                    const VendorInboxScreen(messages: true, ordersOnly: false))),
          ])),
    ]);
  }

  Widget _actionsRow(BuildContext context) {
    return Row(children: [
      Expanded(
          child: FilledButton(
              onPressed: () =>
                  _open(context, const AddProductTabView(fromHome: true)),
              child: Text(_label(context, 'إضافة منتج', 'Add product')))),
      const SizedBox(width: 8),
      Expanded(
          child: OutlinedButton.icon(
              onPressed: () => _open(context, const VendorProductsScreen()),
              icon: const Icon(Icons.inventory_2_outlined, size: 18),
              label: Text(_tr(context, 'products')))),
    ]);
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

Map? _asMap(Object? value) => value is Map ? value : null;
