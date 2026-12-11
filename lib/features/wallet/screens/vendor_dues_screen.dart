import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

/// Delivered sales still held until their due date, as on the website wallet.
class VendorDuesScreen extends StatefulWidget {
  const VendorDuesScreen({super.key});
  @override
  State<VendorDuesScreen> createState() => _VendorDuesState();
}

class _VendorDuesState extends State<VendorDuesScreen> {
  static const color = Color(0xFF00897B);

  /// The website lists up to 50 of them; 10 pages of 20 cover that and more.
  static const maxPages = 10;

  Map<String, dynamic> summary = {};
  List<Map> dues = [];
  bool loading = true;
  String? error;

  bool get ar => Localizations.localeOf(context).languageCode == 'ar';
  String t(String arabic, String english) => ar ? arabic : english;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final found = <Map>[];
      Map<String, dynamic> totals = {};
      var last = 1;
      for (var page = 1; page <= last && page <= maxPages; page++) {
        final response = await VendorWorkspace.instance.client
            .get('/api/v3/seller/invoices', queryParameters: {'page': page});
        totals = Map<String, dynamic>.from(response.data['summary'] as Map);
        final records = response.data['records'] as Map;
        last = (records['last_page'] as num?)?.toInt() ?? 1;
        found.addAll((records['data'] as List? ?? []).whereType<Map>().where(
            (row) =>
                row['locked'] != true &&
                const ['held', 'disputed'].contains(row['status'])));
      }
      // Nearest due date first.
      found.sort((a, b) => '${a['due_at']}'.compareTo('${b['due_at']}'));
      if (!mounted) return;
      setState(() {
        summary = totals;
        dues = found;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void open(Map row) {
    final reference = '${row['order_reference']}';
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => OrderDetailsScreen(
                orderId: int.tryParse(reference),
                accessToken:
                    int.tryParse(reference) == null ? reference : null)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
        appBar: VendorFinanceAppBar(title: t('المستحقات', 'Dues')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (error != null)
                        Text(error!,
                            style: TextStyle(color: theme.colorScheme.error)),
                      VendorBlock(color: color, children: [
                        VendorBlockCell(
                            icon: Icons.event_available_outlined,
                            label: t('معلقة حتى الاستحقاق', 'Held until due'),
                            value: financeMoney(
                                context, summary['total_receivables'])),
                        VendorBlockCell(
                            icon: Icons.calendar_month_outlined,
                            label: t('أقرب استحقاق', 'Next due'),
                            value:
                                financeDate(context, summary['next_due_at'])),
                      ]),
                      const SizedBox(height: 10),
                      for (final row in dues)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: VendorTintCard(
                                color: row['status'] == 'disputed'
                                    ? AppDesign.warning
                                    : color,
                                child: ListTile(
                                    onTap: () => open(row),
                                    leading:
                                        const Icon(Icons.receipt_long_outlined),
                                    title: Text(
                                        '${t('طلب', 'Order')} #${row['order_reference']}'),
                                    subtitle: Text(
                                        '${t('تستحق', 'Due')} ${financeDate(context, row['due_at'])}\n${row['status'] == 'disputed' ? t('قيد مراجعة الإدارة', 'Under review') : t('معلق حتى الاستحقاق', 'Held until due')}'),
                                    isThreeLine: true,
                                    trailing: Text(
                                        financeMoney(context, row['receivable']),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                                fontWeight:
                                                    FontWeight.w800))))),
                      if (dues.isEmpty && error == null)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                                child: Text(t('لا توجد مستحقات معلقة',
                                    'No pending dues')))),
                    ])));
  }
}
