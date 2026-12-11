import 'package:sixvalley_vendor_app/features/profile/widgets/vendor_account_overview.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/product/screens/product_list_screen.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_motion.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

class SellerDashboardOverviewWidget extends StatelessWidget {
  const SellerDashboardOverviewWidget({super.key});
  @override
  Widget build(BuildContext context) =>
      Consumer<WalletController>(builder: (context, wallet, child) {
        final data = wallet.dashboardOverview;
        if (data == null) {
          return const Padding(
              padding: EdgeInsets.all(16), child: VendorAccountOverview());
        }
        final sales = data['sales'] as Map? ?? {};
        String tr(String key) => getTranslated(key, context) ?? key;
        void open(Widget screen) =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
        return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const VendorAccountOverview(),
                  const SizedBox(height: 8),
                  Row(children: [
                    for (final (index, item) in [
                      (
                        'orders',
                        sales['received_orders_count'],
                        Icons.shopping_bag_outlined,
                        const Color(0xFFEF6C00)
                      ),
                      (
                        'sold_units',
                        sales['sold_units'],
                        Icons.bar_chart_rounded,
                        AppDesign.success
                      )
                    ].indexed) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Expanded(
                          child: FadeSlideIn(
                              index: index + 4,
                              child: _StatTile(
                                  label: tr(item.$1),
                                  value: num.tryParse('${item.$2 ?? 0}') ?? 0,
                                  icon: item.$3,
                                  accent: item.$4))),
                    ]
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
      });
}

class _StatTile extends StatelessWidget {
  final String label;
  final num value;
  final IconData icon;
  final Color accent;
  const _StatTile(
      {required this.label,
      required this.value,
      required this.icon,
      required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor)),
      child: Row(children: [
        Icon(icon, color: accent, size: 18),
        const SizedBox(width: 6),
        Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.hintColor))),
        AnimatedCount(
            value: value,
            format: (v) => '${v.round()}',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      ]),
    );
  }
}
