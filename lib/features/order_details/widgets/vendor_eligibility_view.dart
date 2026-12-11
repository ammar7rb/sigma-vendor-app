import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';

/// A restricted order shows its amount only. Without a package the single
/// action is subscribing; with one, [action] places the product in a space.
class VendorEligibilityLockCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final VoidCallback? onRefresh;
  final EdgeInsetsGeometry margin;
  final bool subscribed;
  final Widget? action;
  final VoidCallback? onTap;
  final String? title;
  const VendorEligibilityLockCard(
      {super.key,
      required this.summary,
      this.onRefresh,
      this.subscribed = false,
      this.action,
      this.onTap,
      this.title,
      this.margin = const EdgeInsets.symmetric(horizontal: 12, vertical: 6)});

  @override
  Widget build(BuildContext context) {
    final total = (summary['restricted_amount'] as num? ?? 0).toDouble();
    Future<void> packages() async {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const SellerPackageScreen()));
      onRefresh?.call();
    }

    return Directionality(
        textDirection: TextDirection.rtl,
        child: Card(
          margin: margin,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(title!,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                          color: const Color(0xFF1A428A),
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        const Icon(Icons.lock_outline,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    summary['details_locked'] == true
                                        ? 'مستحقاتك من الطلب'
                                        : 'الجزء المقيد',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                                Text('${total.toStringAsFixed(2)} ج.م',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800)),
                              ]),
                        ),
                        if (!subscribed)
                          FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF1A428A)),
                              onPressed: packages,
                              child: const Text('اشترك واقبل')),
                      ]),
                    ),
                    if (subscribed) ...[
                      const SizedBox(height: 8),
                      const Text(
                          'الطلب غير متاح لأن المنتج غير موجود في مساحة إعلانية',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      if (action != null) ...[
                        const SizedBox(height: 8),
                        action!,
                      ],
                    ],
                  ],
                )),
          ),
        ));
  }
}

class VendorEligibilityView extends StatelessWidget {
  final Map<String, dynamic> order;
  final VoidCallback onRefresh;
  const VendorEligibilityView(
      {super.key, required this.order, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final summary = Map<String, dynamic>.from(order['fulfillment_eligibility']);
    final lines = order['order_details'] as List? ?? [];
    return Directionality(
        textDirection: TextDirection.rtl,
        child: RefreshIndicator(
          onRefresh: () async => onRefresh(),
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 6),
                VendorEligibilityLockCard(
                    summary: summary, onRefresh: onRefresh),
                if (summary['partially_locked'] == true) ...[
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Wrap(spacing: 12, runSpacing: 8, children: [
                        for (final stage in const {
                          'confirmed': 'استلام الطلب',
                          'processing': 'جاري التجهيز',
                          'out_for_delivery': 'جاري الشحن',
                          'delivered': 'تم التسليم'
                        }.entries)
                          Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(
                                  order['order_status'] == stage.key
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  size: 18),
                              label: Text(stage.value)),
                      ])),
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                          'الجزء المتاح: ${(summary['accessible_amount'] as num).toStringAsFixed(2)} ج.م',
                          style: Theme.of(context).textTheme.titleMedium)),
                  for (final line in lines)
                    Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: ListTile(
                            leading: const Icon(Icons.inventory_2_outlined),
                            title: Text(
                                '${line['product_details']?['name'] ?? ''}'),
                            subtitle: Text(
                                'الكمية: ${line['qty']} — سعر التوريد: ${line['price']} ج.م'))),
                  if (order['shipping_address_data'] is Map)
                    Card(
                        margin: const EdgeInsets.all(16),
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text('بيانات تسليم الجزء المتاح',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      '${order['shipping_address_data']['contact_person_name'] ?? ''}'),
                                  Text(
                                      '${order['shipping_address_data']['phone'] ?? ''}'),
                                  Text(
                                      '${order['shipping_address_data']['address'] ?? ''}'),
                                ]))),
                ],
              ]),
        ));
  }
}
