import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';

class SellerPackagePlanCard extends StatelessWidget {
  final SellerPackagePlan plan;
  final bool current;
  final bool selected;

  /// Price of the running subscription, or null when there is none.
  final double? activePrice;
  final Color color;
  final IconData icon;
  final VoidCallback? onSubscribe;
  const SellerPackagePlanCard(
      {super.key,
      required this.plan,
      this.current = false,
      this.selected = false,
      this.activePrice,
      this.color = const Color(0xFF0288D1),
      this.icon = Icons.workspace_premium_outlined,
      this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String label(String arabic, String english) => ar ? arabic : english;
    final unit = ar
        ? {'days': 'يوم', 'months': 'شهر', 'years': 'سنة'}[plan.durationUnit] ??
            plan.durationUnit
        : plan.durationUnit;
    final duration = plan.durationUnit == 'lifetime'
        ? label('مدى الحياة', 'Lifetime')
        : '${plan.durationValue} $unit';
    final upgrade = activePrice != null && plan.packagePrice > activePrice!;
    final (action, actionIcon) = current
        ? (label('تجديد الباقة', 'Renew'), Icons.refresh)
        : activePrice == null
            ? (label('اشترك الآن', 'Subscribe now'), Icons.bolt_outlined)
            : upgrade
                ? (
                    label('ترقية الباقة', 'Upgrade'),
                    Icons.arrow_upward_rounded
                  )
                : (label('اشتراك', 'Subscribe'), Icons.card_membership_outlined);

    Widget fact(IconData fact, String text) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(fact, size: 18),
          const SizedBox(width: 4),
          Text(text,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ]);

    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: VendorTintCard(
            color: color,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: .16),
                            child: Icon(icon, size: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(plan.name,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800)),
                              if (current || selected)
                                Text(
                                    current
                                        ? label('الحالية', 'Current')
                                        : label('المختارة', 'Selected'),
                                    style: TextStyle(
                                        color: color,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                            ])),
                        Text(financeMoney(context, plan.packagePrice),
                            style: theme.textTheme.titleLarge?.copyWith(
                                color: color, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(spacing: 16, runSpacing: 6, children: [
                        fact(Icons.grid_view_outlined,
                            '${plan.productLimit} ${label('إعلانات', 'ads')}'),
                        fact(Icons.schedule_outlined, duration),
                      ]),
                      if (plan.description.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(plan.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall)),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: color,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(40)),
                          onPressed: onSubscribe,
                          icon: Icon(actionIcon,
                              size: 18,
                              color:
                                  onSubscribe == null ? null : Colors.white),
                          label: Text(action)),
                    ]))));
  }
}
