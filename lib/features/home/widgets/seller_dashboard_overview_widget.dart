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
                          child: VendorBlock(
                              color: const Color(0xFFEF6C00),
                              highlight: newOrders > 0,
                              children: [
                                VendorBlockCell(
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
                          child: VendorBlock(color: AppDesign.success, children: [
                            VendorBlockCell(
                                icon: Icons.sell_outlined,
                                label: label('رصيد المبيعات', 'Sales balance'),
                                value: money('available'),
                                onTap: () => open(const SellerFinanceScreen())),
                            VendorBlockCell(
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
                              VendorBlock(color: const Color(0xFF7C4DFF), children: [
                            VendorBlockCell(
                                icon: Icons.workspace_premium_outlined,
                                label: tr('phase5_current_package'),
                                value:
                                    '${subscription['package_name'] ?? tr('phase5_no_package')}',
                                onTap: () => open(const SellerPackageScreen())),
                            VendorBlockCell(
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
                            child: VendorBlock(color: AppDesign.danger, children: [
                          VendorBlockCell(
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
                            child: VendorBlock(
                                color: const Color(0xFF0288D1),
                                children: [
                              VendorBlockCell(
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
                            child: FilledButton(
                                onPressed: () => open(
                                    const AddProductTabView(fromHome: true)),
                                child: Text(label('إضافة منتج', 'Add product')))),
                        const SizedBox(width: 8),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: () =>
                                    open(const VendorProductsScreen()),
                                icon: const Icon(Icons.inventory_2_outlined,
                                    size: 18),
                                label: Text(tr('products')))),
                      ]),
                    ]));
          }));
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
