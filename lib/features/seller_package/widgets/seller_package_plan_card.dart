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
    final duration = _durationLabel(ar, label);
    final (action, actionIcon) = _actionFor(label);
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: VendorTintCard(
            color: color,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderRow(context, theme, label),
                      const SizedBox(height: 10),
                      Wrap(spacing: 16, runSpacing: 6, children: [
                        _buildFactRow(
                            Icons.grid_view_outlined,
                            '${plan.productLimit} ${label('إعلانات', 'ads')}',
                            theme),
                        _buildFactRow(
                            Icons.schedule_outlined, duration, theme),
                      ]),
                      if (plan.description.isNotEmpty)
                        _buildThemePadding(theme),
                      const SizedBox(height: 10),
                      _buildOnSubscribeFilledButton(actionIcon, action),
                    ]))));
  }

  String _durationLabel(bool ar, String Function(String, String) label) {
    final unit = ar
        ? {'days': 'يوم', 'months': 'شهر', 'years': 'سنة'}[plan.durationUnit] ??
            plan.durationUnit
        : plan.durationUnit;
    return plan.durationUnit == 'lifetime'
        ? label('مدى الحياة', 'Lifetime')
        : '${plan.durationValue} $unit';
  }

  (String, IconData) _actionFor(String Function(String, String) label) {
    final upgrade = activePrice != null && plan.packagePrice > activePrice!;
    if (current) return (label('تجديد الباقة', 'Renew'), Icons.refresh);
    if (activePrice == null) {
      return (label('اشترك الآن', 'Subscribe now'), Icons.bolt_outlined);
    }
    if (upgrade) {
      return (label('ترقية الباقة', 'Upgrade'), Icons.arrow_upward_rounded);
    }
    return (label('اشتراك', 'Subscribe'), Icons.card_membership_outlined);
  }

  Row _buildHeaderRow(BuildContext context, ThemeData theme,
      String Function(String, String) label) {
    return Row(children: [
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
          style: theme.textTheme.titleLarge
              ?.copyWith(color: color, fontWeight: FontWeight.w800)),
    ]);
  }

  Row _buildFactRow(IconData fact, String text, ThemeData theme) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(fact, size: 18),
      const SizedBox(width: 4),
      Text(text,
          style: theme.textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600)),
    ]);
  }

  Padding _buildThemePadding(ThemeData theme) {
    return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(plan.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall));
  }

  FilledButton _buildOnSubscribeFilledButton(IconData actionIcon, String action) {
    return FilledButton.icon(
    style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(40)),
    onPressed: onSubscribe,
    icon: Icon(actionIcon,
        size: 18,
        color:
            onSubscribe == null ? null : Colors.white),
    label: Text(action));
  }
}
