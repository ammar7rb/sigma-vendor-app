import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';

class VendorInvoicesScreen extends StatefulWidget {
  const VendorInvoicesScreen({super.key});
  @override
  State<VendorInvoicesScreen> createState() => _VendorInvoicesState();
}

class _VendorInvoicesState extends State<VendorInvoicesScreen> {
  Map<String, dynamic>? data;
  String? error;
  bool loading = true;
  int page = 1;
  String tr(String key) => financeText(context, key);
  String money(dynamic v) => financeMoney(context, v);
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({int? requestedPage}) async {
    setState(() => loading = true);
    try {
      final r = await VendorWorkspace.instance.client.get(
          '/api/v3/seller/invoices',
          queryParameters: {'page': requestedPage ?? page});
      if (mounted) {
        setState(() {
          data = Map<String, dynamic>.from(r.data);
          page = requestedPage ?? page;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void openOrder(String reference) {
    final orderId = int.tryParse(reference);
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => OrderDetailsScreen(
                orderId: orderId,
                accessToken: orderId == null ? reference : null)));
  }

  String label(String ar, String en) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  String statusLabel(Object? status) => switch (status) {
        'held' => label('قيد الاستحقاق', 'Awaiting settlement'),
        'disputed' => label('قيد المراجعة', 'Under review'),
        'released' || 'settled' => label('تمت التسوية', 'Settled'),
        'reversed' => label('تم عكس التسوية', 'Reversed'),
        _ => label('الحالة غير متاحة', 'Status unavailable'),
      };

  Widget invoiceCard(Map item) {
    final locked = item['locked'] == true;
    final scheme = Theme.of(context).colorScheme;
    final settled = const ['released', 'settled'].contains(item['status']);
    final reference = item['order_reference']?.toString().trim();
    final documentOrderId = locked ? null : int.tryParse(reference ?? '');
    final companyRate = double.tryParse('${item['company_rate']}');
    final locale = Localizations.localeOf(context).languageCode;
    final rate = companyRate != null && companyRate.isFinite
        ? NumberFormat('0.###%', locale).format(companyRate / 100)
        : null;
    return VendorTintCard(
      color: locked
          ? scheme.outline
          : settled
              ? AppDesign.success
              : scheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(locked ? Icons.lock_outline : Icons.receipt_long_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    locked
                        ? '${label('طلب', 'Order')} •••${item['order_number_suffix'] ?? '—'}'
                        : '${label('فاتورة', 'Invoice')} ${item['invoice_number'] ?? '—'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(locked
                ? label('إجمالي الطلب', 'Order total')
                : label('صافي مستحقك', 'Net receivable')),
            Text(money(locked ? item['order_amount'] : item['receivable']),
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            if (locked)
              Text(tr('vendor_order_waiting_for_administrative_release'))
            else ...[
              VendorTintCard(
                color: settled ? AppDesign.success : AppDesign.warning,
                child: VendorBlockCell(
                  icon: settled ? Icons.check_circle_outline : Icons.schedule,
                  label: statusLabel(item['status']),
                  value: item['due_at'] == null
                      ? null
                      : financeDate(context, item['due_at']),
                ),
              ),
              if (item['order_total'] != null ||
                  item['company_share'] != null ||
                  rate != null) ...[
                const SizedBox(height: 8),
                VendorTintCard(
                  color: scheme.primary,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item['order_total'] != null)
                          invoiceAmount(
                            label('إجمالي الطلب', 'Order total'),
                            money(item['order_total']),
                          ),
                        if (item['company_share'] != null || rate != null)
                          invoiceAmount(
                            label('حصة الشركة', 'Company share'),
                            [
                              if (item['company_share'] != null)
                                money(item['company_share']),
                              if (rate != null) rate,
                            ].join(' · '),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            if (reference != null && reference.isNotEmpty) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => openOrder(reference),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(tr('view_order')),
              ),
            ],
            if (documentOrderId != null && documentOrderId > 0)
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        VendorInvoiceDocumentScreen(order: '$documentOrderId'),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(label('عرض الفاتورة PDF', 'View invoice PDF')),
              ),
          ],
        ),
      ),
    );
  }

  Widget invoiceAmount(String title, String amount) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(amount, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final summary = data?['summary'] as Map? ?? {};
    final records = data?['records'] as Map? ?? {};
    final invoices = (records['data'] as List? ?? []).whereType<Map>();
    final lastPage = (records['last_page'] as num?)?.toInt() ?? 1;
    return Scaffold(
      appBar: VendorFinanceAppBar(title: tr('vendor_invoices')),
      body: loading && data == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => load(requestedPage: 1),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (loading) const LinearProgressIndicator(),
                      if (error != null) ...[
                        Text(error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                        TextButton(
                            onPressed: loading ? null : () => load(),
                            child: Text(tr('retry'))),
                      ],
                      if (data != null) ...[
                        VendorBlock(
                          color: AppDesign.primary,
                          children: [
                            VendorBlockCell(
                              icon: Icons.account_balance_wallet_outlined,
                              label: label(
                                  'المستحقات المعلقة', 'Pending receivables'),
                              value: money(summary['total_receivables']),
                            ),
                            VendorBlockCell(
                              icon: Icons.check_circle_outline,
                              label: label('تمت تسويتها', 'Settled'),
                              value: money(summary['settled_total']),
                            ),
                          ],
                        ),
                        if (summary['next_due_at'] != null) ...[
                          const SizedBox(height: 10),
                          VendorBlock(
                            color: AppDesign.success,
                            children: [
                              VendorBlockCell(
                                icon: Icons.event_outlined,
                                label:
                                    '${tr('nearest_entitlement_date')} · ${financeDate(context, summary['next_due_at'])}',
                                value: money(summary['next_due_amount']),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (invoices.isEmpty)
                          Text(label('مافيش فواتير لسه', 'No invoices yet')),
                        for (final item in invoices)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: invoiceCard(item),
                          ),
                        if (lastPage > 1)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: page > 1 && !loading
                                    ? () => load(requestedPage: page - 1)
                                    : null,
                                child: Text(tr('previous')),
                              ),
                              Text('$page / $lastPage'),
                              TextButton(
                                onPressed: page < lastPage && !loading
                                    ? () => load(requestedPage: page + 1)
                                    : null,
                                child: Text(tr('next')),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
