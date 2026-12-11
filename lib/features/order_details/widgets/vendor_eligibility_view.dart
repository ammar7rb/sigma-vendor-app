import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';

class VendorEligibilityLockCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final VoidCallback? onRefresh;
  final EdgeInsetsGeometry margin;
  const VendorEligibilityLockCard(
      {super.key,
      required this.summary,
      this.onRefresh,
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
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.lock_outline,
                        size: 18, color: Color(0xFFB42318)),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(
                            summary['pending_on_vendor_side'] == true
                                ? 'طلبات معلقة من جهة التاجر'
                                : 'لديك طلب جديد بانتظارك',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                  ]),
                  const SizedBox(height: 8),
                  _LockedAmount(
                      label: summary['details_locked'] == true
                          ? 'مستحقاتك من الطلب'
                          : 'الجزء المقيد',
                      amount: total,
                      dueAt: _earliestDue(summary)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                        child: OutlinedButton(
                            child: const Text('عرض التفاصيل'),
                            onPressed: () => showDialog<void>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                        title: const Text(
                                            'برجاء اختيار إحدى الباقات',
                                            textDirection: TextDirection.rtl),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(dialogContext),
                                              child: const Text('إغلاق')),
                                          TextButton(
                                              onPressed: () {
                                                Navigator.pop(dialogContext);
                                                packages();
                                              },
                                              child:
                                                  const Text('اختيار باقة')),
                                        ])))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: FilledButton(
                            onPressed: packages,
                            child: const Text('اشترك واقبل'))),
                  ]),
                ],
              )),
        ));
  }
}

DateTime? _earliestDue(Map<String, dynamic> summary) {
  DateTime? earliest;
  for (final portion in (summary['portions'] as List? ?? [])) {
    if (portion is! Map || portion['status'] != 'locked') continue;
    final due = DateTime.tryParse('${portion['pending_due_at']}');
    if (due != null && (earliest == null || due.isBefore(earliest))) {
      earliest = due;
    }
  }
  return earliest;
}

/// Restricted amount with the time left before the order moves to pending.
class _LockedAmount extends StatefulWidget {
  final String label;
  final double amount;
  final DateTime? dueAt;
  const _LockedAmount({required this.label, required this.amount, this.dueAt});

  @override
  State<_LockedAmount> createState() => _LockedAmountState();
}

class _LockedAmountState extends State<_LockedAmount> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.dueAt != null) {
      _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.dueAt?.toLocal().difference(DateTime.now());
    final countdown = left == null
        ? null
        : left.isNegative
            ? 'انتهت المهلة'
            : 'متبقٍ ${left.inHours} س ${left.inMinutes.remainder(60)} د';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: const Color(0xFF1A428A),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            if (countdown != null)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.timer_outlined,
                    color: Colors.white, size: 14),
                const SizedBox(width: 4),
                Text(countdown,
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ]),
          ]),
        ),
        Text('${widget.amount.toStringAsFixed(2)} ج.م',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800)),
      ]),
    );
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
