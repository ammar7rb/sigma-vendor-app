import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_debt_panel.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_withdrawal_methods_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_balance_funding_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/withdrawal_details_sheet.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

class SellerFinanceScreen extends StatefulWidget {
  final bool fromNotification;
  final String initialSection;
  const SellerFinanceScreen(
      {super.key,
      this.fromNotification = false,
      this.initialSection = 'balance'});
  @override
  State<SellerFinanceScreen> createState() => _SellerFinanceState();
}

class _SellerFinanceState extends State<SellerFinanceScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? data;
  String? error;
  bool loading = false, submitting = false;
  int withdrawalsPage = 1, transactionsPage = 1, depositsPage = 1;
  bool get isPayments => widget.initialSection == 'operating';
  bool get isOverview => !isPayments;
  int? methodId;
  bool withdrawOpen = false, showRecords = false;
  final amount = TextEditingController();
  String requestKey = withdrawalRequestKey();
  String tr(String key) => financeText(context, key);
  String money(dynamic v) => financeMoney(context, v);
  String t(String arabic, String english) =>
      Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    amount.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final r = await VendorWorkspace.instance.client
          .get('/api/v3/seller/balance', queryParameters: {
        'transactions_page': transactionsPage,
        'deposits_page': depositsPage,
        if (!isOverview) 'wallet_target': widget.initialSection,
        if (isOverview) 'ledger_bucket': 'available',
        'withdrawals_page': withdrawalsPage
      });
      if (mounted) {
        setState(() {
          data = Map<String, dynamic>.from(r.data);
          error = null;
          final methods = data!['withdrawal_methods'] as List? ?? [];
          if (!methods.any((m) => m['id'] == methodId)) methodId = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> fund(String target) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SellerBalanceFundingScreen(walletTarget: target)));
    if (mounted) load();
  }

  Future<void> withdraw() async {
    final value = double.tryParse(amount.text);
    final available = double.tryParse(PriceConverter.convertPriceWithoutSymbol(
            context,
            double.tryParse('${data?['financial_summary']?['available']}') ??
                0)) ??
        0;
    if (methodId == null ||
        value == null ||
        !value.isFinite ||
        value <= 0 ||
        value > available) {
      setState(() => error = tr('invalid_withdraw_request'));
      return;
    }
    setState(() => submitting = true);
    try {
      await VendorWorkspace.instance.client
          .post('/api/v3/seller/balance/withdraw', data: {
        'saved_method_id': methodId,
        'amount': value,
        'request_key': requestKey
      });
      if (!mounted) return;
      amount.clear();
      requestKey = withdrawalRequestKey();
      await load();
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
                icon: const Icon(Icons.hourglass_top_rounded, size: 40),
                title: Text(tr('withdraw_request_submitted')),
                content: Text(tr('withdraw_review_message'),
                    textAlign: TextAlign.center),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(tr('close')))
                ],
              ));
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> cancel(Map row) async {
    if (submitting) return;
    setState(() => submitting = true);
    try {
      await VendorWorkspace.instance.client.dio!.delete(
          '/api/v3/seller/close-withdraw-request',
          data: {'id': row['id']});
      await load();
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Widget pager(
          Map records, int page, VoidCallback previous, VoidCallback next) =>
      (records['last_page'] ?? 1) <= 1
          ? const SizedBox.shrink()
          : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              TextButton(
                  onPressed: !loading && page > 1 ? previous : null,
                  child: Text(tr('previous'))),
              Text('$page / ${records['last_page']}'),
              TextButton(
                  onPressed: !loading && page < records['last_page']
                      ? next
                      : null,
                  child: Text(tr('next')))
            ]);

  Widget hero(String label, dynamic value, {String? note, Widget? action}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: AppDesign.primary, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(label, style: TextStyle(color: scheme.onPrimary)),
          const SizedBox(height: 4),
          Text(money(value),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: scheme.onPrimary, fontWeight: FontWeight.w700)),
          if (note != null)
            Text(note,
                style: TextStyle(
                    color: scheme.onPrimary.withValues(alpha: .8),
                    fontSize: 12)),
          if (action != null) ...[const SizedBox(height: 14), action],
        ]));
  }

  Widget heroButton(String label, IconData icon, VoidCallback? onPressed) =>
      ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: Colors.white,
              foregroundColor: AppDesign.primary,
              disabledBackgroundColor: Colors.white24,
              disabledForegroundColor: Colors.white70,
              minimumSize: const Size.fromHeight(46)),
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label));

  Widget withdrawForm(List methods) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (methods.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                  initialValue: methodId,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: tr('selected_withdrawal_method')),
                  items: methods
                      .map((m) => DropdownMenuItem<int>(
                          value: m['id'],
                          child: Text('${m['method_name']}',
                              overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: submitting
                      ? null
                      : (v) => setState(() => methodId = v)),
              const SizedBox(height: 12),
              TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      InputDecoration(labelText: tr('withdrawal_amount'))),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: submitting ? null : withdraw,
                  child: submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(tr('submit_withdrawal_request'))),
            ],
            TextButton(
                onPressed: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const VendorWithdrawalMethodsScreen()));
                  if (mounted) load();
                },
                child: Text(methods.isEmpty
                    ? t('إضافة طريقة سحب', 'Add a withdrawal method')
                    : tr('manage_withdrawal_methods'))),
          ])));

  Widget rowIcon(IconData icon, Color color) => CircleAvatar(
      backgroundColor: color.withValues(alpha: .1),
      child: Icon(icon, color: color, size: 20));

  Widget rows(List<Widget> tiles) => tiles.isEmpty
      ? Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(children: [
            Icon(Icons.receipt_long_outlined,
                size: 36, color: Theme.of(context).hintColor),
            const SizedBox(height: 8),
            Text(tr('no_data_found'),
                style: TextStyle(color: Theme.of(context).hintColor)),
          ]))
      : Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (final (index, tile) in tiles.indexed) ...[
              if (index > 0)
                Divider(height: 1, color: Theme.of(context).dividerColor),
              tile
            ]
          ]));

  Widget transactionTile(Map row) {
    final credit = row['direction'] == 'credit';
    final color = credit ? AppDesign.success : AppDesign.danger;
    return ListTile(
        leading: rowIcon(
            credit
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color),
        title: Text(tr(credit ? 'wallet_credit' : 'wallet_debit')),
        subtitle: Text(
            '${financeDate(context, row['created_at'])} · ${row['transaction_number'] ?? 'WLT-${row['id']}'}'),
        trailing: Text('${credit ? '+' : '-'} ${money(row['amount'])}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700)));
  }

  Widget depositTile(Map row) => ListTile(
      leading: rowIcon(Icons.add_card_outlined, AppDesign.primary),
      title: Text(money(row['amount'])),
      subtitle: Text(
          '${tr('funding_status_${row['status']}')} · ${financeDate(context, row['created_at'])}\n${row['transaction_number'] ?? 'ADM${row['id']}'}${row['rejection_reason'] == null ? '' : '\n${row['rejection_reason']}'}'),
      isThreeLine: true);

  Widget withdrawalTile(Map row) => ListTile(
      leading: rowIcon(Icons.outbox_outlined, AppDesign.primary),
      onTap: () => showWithdrawalDetailsSheet(context, row, money: money),
      title: Text(money(row['amount'])),
      subtitle: Text(
          '${withdrawalStatusLabel(context, row)} · ${financeDate(context, row['created_at'])}\n${row['transaction_number'] ?? 'MP${row['id']}'}'),
      isThreeLine: true,
      trailing: row['approved'] == 0 && row['reviewed_at'] == null
          ? TextButton(
              onPressed: submitting ? null : () => cancel(row),
              child: Text(tr('cancel')))
          : null);

  void openPayments() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              const SellerFinanceScreen(initialSection: 'operating')));

  @override
  Widget build(BuildContext context) {
    final summary = data?['financial_summary'] as Map? ?? {};
    final transactions = data?['transactions'] as Map? ?? {};
    final deposits = data?['deposits'] as Map? ?? {};
    final withdrawals = data?['withdrawals'] as Map? ?? {};
    final methods = data?['withdrawal_methods'] as List? ?? [];
    final available = double.tryParse('${summary['available']}') ?? 0;
    final pending = double.tryParse('${summary['pending_withdraw']}') ?? 0;
    return Scaffold(
        appBar: VendorFinanceAppBar(
            title: tr(isPayments ? 'payments_balance' : 'finance_my_wallet')),
        body: loading && data == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            children: [
                              if (error != null)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Text(error!,
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error))),
                              if (data != null) ...[
                                VendorDebtPanel(
                                    debt: data?['vendor_debt'] as Map? ?? {},
                                    deposits:
                                        deposits['data'] as List? ?? []),
                                if (isOverview) ...[
                                  hero(
                                      tr('available_balance'),
                                      summary['available'],
                                      note: pending > 0
                                          ? '${tr('pending_withdrawal_amount')}: ${money(pending)}'
                                          : null,
                                      action: heroButton(
                                          t('سحب الرصيد', 'Withdraw'),
                                          withdrawOpen
                                              ? Icons.expand_less_rounded
                                              : Icons.outbox_outlined,
                                          available > 0 || methods.isEmpty
                                              ? () => setState(() =>
                                                  withdrawOpen = !withdrawOpen)
                                              : null)),
                                  if (withdrawOpen) ...[
                                    const SizedBox(height: 8),
                                    withdrawForm(methods)
                                  ],
                                  const SizedBox(height: 12),
                                  Card(
                                      clipBehavior: Clip.antiAlias,
                                      child: ListTile(
                                          onTap: openPayments,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 6),
                                          leading: rowIcon(
                                              Icons.credit_card_outlined,
                                              AppDesign.primary),
                                          title: Text(tr('payments_balance')),
                                          subtitle: Text(
                                              money(summary['operating']),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium),
                                          trailing: OutlinedButton(
                                              onPressed: () =>
                                                  fund('operating'),
                                              child: Text(
                                                  t('شحن', 'Top up'))))),
                                ] else
                                  hero(tr('payments_balance'),
                                      summary['operating'],
                                      action: heroButton(
                                          t('شحن الرصيد', 'Top up'),
                                          Icons.add_rounded,
                                          () => fund('operating'))),
                                const SizedBox(height: 20),
                                SegmentedButton<bool>(
                                    showSelectedIcon: false,
                                    style: SegmentedButton.styleFrom(
                                        selectedBackgroundColor:
                                            AppDesign.primary,
                                        selectedForegroundColor: Colors.white),
                                    segments: [
                                      ButtonSegment(
                                          value: false,
                                          label:
                                              Text(t('الحركات', 'Activity'))),
                                      ButtonSegment(
                                          value: true,
                                          label: Text(isOverview
                                              ? t('السحوبات', 'Withdrawals')
                                              : t('الإيداعات', 'Deposits'))),
                                    ],
                                    selected: {showRecords},
                                    onSelectionChanged: (value) => setState(
                                        () => showRecords = value.first)),
                                const SizedBox(height: 12),
                                if (!showRecords) ...[
                                  rows([
                                    for (final row
                                        in (transactions['data'] as List? ??
                                                [])
                                            .where((row) =>
                                                !isOverview ||
                                                row['bucket'] == 'available'))
                                      transactionTile(row as Map)
                                  ]),
                                  pager(transactions, transactionsPage, () {
                                    transactionsPage--;
                                    load();
                                  }, () {
                                    transactionsPage++;
                                    load();
                                  }),
                                ] else if (isOverview) ...[
                                  rows([
                                    for (final row
                                        in withdrawals['data'] as List? ?? [])
                                      withdrawalTile(row as Map)
                                  ]),
                                  pager(withdrawals, withdrawalsPage, () {
                                    withdrawalsPage--;
                                    load();
                                  }, () {
                                    withdrawalsPage++;
                                    load();
                                  }),
                                ] else ...[
                                  rows([
                                    for (final row
                                        in deposits['data'] as List? ?? [])
                                      depositTile(row as Map)
                                  ]),
                                  pager(deposits, depositsPage, () {
                                    depositsPage--;
                                    load();
                                  }, () {
                                    depositsPage++;
                                    load();
                                  }),
                                ],
                              ]
                            ])))));
  }
}
