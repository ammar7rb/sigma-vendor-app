import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

/// A tinted, rounded panel: the home page style used across vendor pages.
class VendorTintCard extends StatelessWidget {
  final Color color;
  final bool highlight;
  final Widget child;
  const VendorTintCard(
      {super.key,
      required this.color,
      required this.child,
      this.highlight = false});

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
      child: IconTheme.merge(data: IconThemeData(color: color), child: child),
    );
  }
}

/// A block shared by several cells, with a divider between them.
class VendorBlock extends StatelessWidget {
  final Color color;
  final bool highlight;
  final List<VendorBlockCell> children;
  const VendorBlock(
      {super.key,
      required this.color,
      required this.children,
      this.highlight = false});

  @override
  Widget build(BuildContext context) => VendorTintCard(
        color: color,
        highlight: highlight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (index, cell) in children.indexed) ...[
                if (index > 0)
                  VerticalDivider(
                      width: 1,
                      indent: 12,
                      endIndent: 12,
                      color: color.withValues(alpha: .35)),
                Expanded(child: cell),
              ]
            ]),
          ),
        ),
      );
}

/// Icon, label and optional value.
class VendorBlockCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  const VendorBlockCell(
      {super.key,
      required this.icon,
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
                mainAxisSize: MainAxisSize.min,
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
