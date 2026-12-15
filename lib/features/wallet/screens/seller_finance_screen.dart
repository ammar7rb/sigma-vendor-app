import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_debt_panel.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_withdrawal_methods_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_balance_funding_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/vendor_dues_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/vendor_invoices_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/withdrawal_details_sheet.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

class SellerFinanceScreen extends StatefulWidget {
  final bool fromNotification;
  final bool embedded;
  final String initialSection;

  /// Empty for the wallet itself; 'activity', 'withdrawals' or 'debts' for
  /// the page behind each of its blocks.
  final String page;
  const SellerFinanceScreen(
      {super.key,
      this.fromNotification = false,
      this.embedded = false,
      this.initialSection = 'balance',
      this.page = ''});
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
    if (loading || !mounted) return;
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

  double? _availableForWithdrawal() {
    final summary = data?['financial_summary'];
    if (summary is! Map) return null;
    final available = double.tryParse('${summary['available']}');
    if (available == null || !available.isFinite) return null;
    return double.tryParse(PriceConverter.convertPriceWithoutSymbol(context, available));
  }

  Future<void> withdraw() async {
    if (submitting || !mounted) return;
    final value = double.tryParse(amount.text);
    final available = _availableForWithdrawal();
    if (methodId == null || available == null || !available.isFinite ||
        value == null || !value.isFinite || value < 0.01 || value > available) {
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
    if (submitting || !mounted) return;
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

  static const paymentsColor = Color(0xFF0288D1);

  /// One balance in the home page block style, with its action below.
  Widget balanceBlock(String label, dynamic value,
      {required IconData icon,
      required Color color,
      String? note,
      VoidCallback? onTap,
      Widget? action}) {
    return VendorTintCard(
        color: color,
        child: InkWell(
            onTap: onTap,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VendorBlockCell(icon: icon, label: label, value: money(value)),
                  if (note != null)
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(note,
                            style: Theme.of(context).textTheme.bodySmall)),
                  if (action != null)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: action),
                ])));
  }

  Widget blockButton(
          String label, IconData icon, Color color, VoidCallback? onPressed) =>
      ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: color,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(40)),
          onPressed: onPressed,
          icon: Icon(icon, size: 18, color: onPressed == null ? null : Colors.white),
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
          '${withdrawalStatusLabel(context, row)} · ${financeDate(context, row['created_at'])}\n${row['transaction_number'] ?? 'MP${row['id']}'}${row['withdrawal_method_fields'] is Map && row['withdrawal_method_fields']['method_name'] != null ? ' · ${row['withdrawal_method_fields']['method_name']}' : ''}'),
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

  void push(Widget screen) => Navigator.push(
          context, MaterialPageRoute(builder: (_) => screen))
      .then((_) {
        if (mounted) load();
      });

  Widget tile(String label, IconData icon, Color color,
          {String? value, required Widget screen}) =>
      Expanded(
          child: VendorTintCard(
              color: color,
              child: InkWell(
                  onTap: () => push(screen),
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 28),
                            const SizedBox(height: 8),
                            Text(label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            Text(value ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall),
                          ])))));

  Widget tileRow(Widget first, Widget second) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [first, const SizedBox(width: 10), second]));

  /// The website wallet's sections, each opening its own page.
  List<Widget> sections(Map summary) => [
        tileRow(
            tile(t('حركات المحفظة', 'Wallet activity'),
                Icons.swap_vert_rounded, const Color(0xFF3F51B5),
                screen: const SellerFinanceScreen(page: 'activity')),
            tile(t('السحوبات', 'Withdrawals'), Icons.outbox_outlined,
                const Color(0xFFEF6C00),
                value: money(summary['pending_withdraw']),
                screen: const SellerFinanceScreen(page: 'withdrawals'))),
        tileRow(
            tile(t('المستحقات', 'Dues'), Icons.event_available_outlined,
                const Color(0xFF00897B),
                value: money(summary['pending']),
                screen: const VendorDuesScreen()),
            tile(t('المديونيات', 'Debts'), Icons.error_outline_rounded,
                AppDesign.danger,
                value: debtMoney(
                    (data?['vendor_debt'] as Map?)?['outstanding_debt']),
                screen: const SellerFinanceScreen(page: 'debts'))),
        tileRow(
            tile(t('طرق السحب', 'Withdrawal methods'),
                Icons.account_balance_outlined, const Color(0xFF7C4DFF),
                screen: const VendorWithdrawalMethodsScreen()),
            tile(t('الفواتير', 'Invoices'), Icons.receipt_long_outlined,
                const Color(0xFF546E7A),
                screen: const VendorInvoicesScreen())),
      ];

  Widget debtFact(String label, String value) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
      ]));

  List<Widget> debtRecords(Map debt, List deposits) {
    final charges = (debt['charges'] as List? ?? []).whereType<Map>().toList();
    final repaid = deposits
        .whereType<Map>()
        .where((row) => row['debt_allocation'] is Map)
        .toList();
    const kinds = {
      'cancellation_penalty': 'رسوم إلغاء طلب',
      'extra_ad': 'مساحة إعلانية إضافية',
      'administrative': 'مديونية إدارية',
    };
    return [
      VendorBlock(color: AppDesign.danger, children: [
        VendorBlockCell(
            icon: Icons.error_outline_rounded,
            label: t('إجمالي المديونيات المستحقة', 'Outstanding debts'),
            value: debtMoney(debt['outstanding_debt'])),
      ]),
      const SizedBox(height: 10),
      for (final charge in charges)
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Builder(builder: (context) {
              final amount = double.tryParse('${charge['amount']}') ?? 0;
              final left = double.tryParse('${charge['outstanding']}') ?? 0;
              final color = left > 0 ? AppDesign.danger : AppDesign.success;
              return VendorTintCard(
                  color: color,
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(
                                      kinds[charge['kind']] ??
                                          '${charge['kind']}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800))),
                              Text(
                                  left > 0
                                      ? t('مستحقة', 'Open')
                                      : t('مسددة', 'Paid'),
                                  style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w700)),
                            ]),
                            Text(
                                '${charge['reference']} · ${financeDate(context, charge['assessed_at'])}',
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 8),
                            Row(children: [
                              debtFact(t('القيمة', 'Amount'),
                                  debtMoney(amount)),
                              debtFact(t('المسدد', 'Paid'),
                                  debtMoney(amount > left ? amount - left : 0)),
                              debtFact(t('المتبقي', 'Remaining'),
                                  debtMoney(left)),
                            ]),
                          ])));
            })),
      if (charges.isEmpty) rows(const []),
      for (final deposit in repaid)
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: VendorTintCard(
                color: const Color(0xFF0288D1),
                child: ExpansionTile(
                    shape: const Border(),
                    title: Text(
                        '${t('سداد من إيداع', 'Repaid from deposit')} ${deposit['transaction_number'] ?? deposit['id']}'),
                    childrenPadding: const EdgeInsets.all(12),
                    children: [
                      DepositAllocationDetails(
                          allocation: Map<String, dynamic>.from(
                              deposit['debt_allocation']))
                    ]))),
    ];
  }

  List<Widget> activity(Map transactions) => [
        rows([
          for (final row in (transactions['data'] as List? ?? []).where(
              (row) => !isOverview || row['bucket'] == 'available'))
            transactionTile(row as Map)
        ]),
        pager(transactions, transactionsPage, () {
          transactionsPage--;
          load();
        }, () {
          transactionsPage++;
          load();
        }),
      ];

  @override
  Widget build(BuildContext context) {
    final summary = data?['financial_summary'] as Map? ?? {};
    final transactions = data?['transactions'] as Map? ?? {};
    final deposits = data?['deposits'] as Map? ?? {};
    final withdrawals = data?['withdrawals'] as Map? ?? {};
    final methods = data?['withdrawal_methods'] as List? ?? [];
    final available = double.tryParse('${summary['available']}') ?? 0;
    return Scaffold(
        appBar: VendorFinanceAppBar(
            showLogo: widget.embedded,
            title: switch (widget.page) {
          'activity' => t('حركات المحفظة', 'Wallet activity'),
          'withdrawals' => t('السحوبات', 'Withdrawals'),
          'debts' => t('المديونيات', 'Debts'),
          _ => tr(isPayments ? 'payments_balance' : 'finance_my_wallet'),
        }),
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
                              if (data != null && widget.page.isEmpty) ...[
                                if (isPayments)
                                  VendorDebtPanel(
                                      debt: data?['vendor_debt'] as Map? ?? {},
                                      deposits:
                                          deposits['data'] as List? ?? []),
                                if (isOverview) ...[
                                  balanceBlock(
                                      tr('available_balance'),
                                      summary['available'],
                                      icon: Icons.sell_outlined,
                                      color: AppDesign.success,
                                      action: blockButton(
                                          t('طلب سحب', 'Request withdrawal'),
                                          withdrawOpen
                                              ? Icons.expand_less_rounded
                                              : Icons.outbox_outlined,
                                          AppDesign.success,
                                          available > 0 || methods.isEmpty
                                              ? () => setState(() =>
                                                  withdrawOpen = !withdrawOpen)
                                              : null)),
                                  if (withdrawOpen) ...[
                                    const SizedBox(height: 8),
                                    withdrawForm(methods)
                                  ],
                                  const SizedBox(height: 10),
                                  balanceBlock(
                                      tr('payments_balance'),
                                      summary['operating'],
                                      icon: Icons.payments_outlined,
                                      color: paymentsColor,
                                      onTap: openPayments,
                                      action: blockButton(
                                          t('شحن', 'Top up'),
                                          Icons.account_balance_wallet_outlined,
                                          paymentsColor,
                                          () => fund('operating'))),
                                ] else
                                  balanceBlock(tr('payments_balance'),
                                      summary['operating'],
                                      icon: Icons.payments_outlined,
                                      color: paymentsColor,
                                      action: blockButton(
                                          t('شحن الرصيد', 'Top up'),
                                          Icons.account_balance_wallet_outlined,
                                          paymentsColor,
                                          () => fund('operating'))),
                                if (isOverview)
                                  ...sections(summary)
                                else ...[
                                  const SizedBox(height: 20),
                                  SegmentedButton<bool>(
                                      showSelectedIcon: false,
                                      style: SegmentedButton.styleFrom(
                                          selectedBackgroundColor:
                                              AppDesign.primary,
                                          selectedForegroundColor:
                                              Colors.white),
                                      segments: [
                                        ButtonSegment(
                                            value: false,
                                            label: Text(
                                                t('الحركات', 'Activity'))),
                                        ButtonSegment(
                                            value: true,
                                            label: Text(
                                                t('الإيداعات', 'Deposits'))),
                                      ],
                                      selected: {showRecords},
                                      onSelectionChanged: (value) => setState(
                                          () => showRecords = value.first)),
                                  const SizedBox(height: 12),
                                  if (!showRecords)
                                    ...activity(transactions)
                                  else ...[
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
                                ],
                              ],
                              if (data != null && widget.page == 'activity')
                                ...activity(transactions),
                              if (data != null &&
                                  widget.page == 'withdrawals') ...[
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
                              ],
                              if (data != null && widget.page == 'debts')
                                ...debtRecords(
                                    data?['vendor_debt'] as Map? ?? {},
                                    deposits['data'] as List? ?? []),
                            ])))));
  }
}
