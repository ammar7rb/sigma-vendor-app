import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/vendor_eligibility_view.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

class _ProofInputException implements Exception {
  final String message;
  const _ProofInputException(this.message);
}

class VendorFulfillmentView extends StatefulWidget {
  final Map<String, dynamic> order;
  final Future<void> Function() onRefresh;
  const VendorFulfillmentView({
    super.key,
    required this.order,
    required this.onRefresh,
  });
  @override
  State<VendorFulfillmentView> createState() => _VendorFulfillmentViewState();
}

class _VendorFulfillmentViewState extends State<VendorFulfillmentView> {
  bool busy = false;
  static const labels = {
    'accept': 'قبول الطلب وبدء التجهيز',
    'reject': 'رفض الطلب',
    'preparing': 'بدء التجهيز',
    'ready': 'جاهز للتسليم للشحن',
    'shipping': 'بدء الشحن',
    'cancel': 'إلغاء الطلب',
  };
  String money(dynamic amount) =>
      '${(double.tryParse('$amount') ?? 0).toStringAsFixed(2)} ج.م';

  void message(Object error) {
    if (!mounted) return;
    final data = error is DioException ? error.response?.data : null;
    final text = error is _ProofInputException
        ? error.message
        : data is Map
            ? '${data['message'] ?? 'تعذر تنفيذ الإجراء؛ حدّث التفاصيل وحاول مجددًا.'}'
            : 'تعذر تنفيذ الإجراء؛ حدّث التفاصيل وحاول مجددًا.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, textDirection: TextDirection.rtl)),
    );
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await task();
    } catch (error) {
      message(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> unlock(Map portion) => run(() async {
        final response = await VendorWorkspace.instance.client.get(
          '/api/v3/seller/fulfillment-requests/${portion['id']}/unlock-quote',
        );
        final quote = Map<String, dynamic>.from(response.data['quote']);
        if (quote['already_unlocked'] == true) {
          await widget.onRefresh();
          return;
        }
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('إضافة المنتج لمساحة إعلانية'),
              content: SingleChildScrollView(
                child: Text(
                  '${quote['extra_count']}' == '0'
                      ? 'عندك مساحة فاضية؛ المنتج هيتحط فيها من غير أي رسوم، وتفاصيل الطلب هتظهر لك كاملة.'
                      : 'مساحاتك كلها مشغولة، فهتتضاف مساحة إضافية لحد نهاية باقتك.\n\n'
                          'المساحات الإضافية: ${quote['extra_count']}\n'
                          'سعر المساحة: ${money(quote['unit_price'])}\nالإجمالي: ${money(quote['total'])}\n'
                          'يُخصم من رصيد المدفوعات: ${money(quote['wallet_debit'])}\nيُسجَّل مديونية: ${money(quote['debt'])}\n\n'
                          'المديونية بتتسدد من الإيداع الجاي.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('رجوع'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text('${quote['extra_count']}' == '0'
                      ? 'أضف المنتج وافتح الطلب'
                      : 'أضف المساحة وافتح الطلب'),
                ),
              ],
            ),
          ),
        );
        if (confirmed != true) return;
        await VendorWorkspace.instance.client.post(
          '/api/v3/seller/fulfillment-requests/${portion['id']}/unlock',
          data: {'token': quote['token']},
        );
        await widget.onRefresh();
      });

  Future<void> decide(Map portion, String action) => run(() async {
        var reason = '';
        final penalty = portion['cancellation_preview'] as Map? ?? {};
        final needsReason = action == 'reject' || action == 'cancel';
        bool confirmed = false;
        confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => Directionality(
                textDirection: TextDirection.rtl,
                child: StatefulBuilder(
                  builder: (context, refreshDialog) => AlertDialog(
                    title: Text(labels[action] ?? action),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (action == 'accept')
                            Text(
                              'هتقبل الطلب ويبدأ تجهيزه. مستحقك منه: ${money(portion['amount'])}.',
                            ),
                          if (action == 'reject')
                            const Text('اكتب سبب رفض الطلب.'),
                          if (action == 'cancel')
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'هل أنت متأكد من إلغاء الطلب؟ ولا يمكن التراجع.',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          if (action == 'cancel')
                            Text(
                              'غرامة الإلغاء: ${money(penalty['assessed_amount'])}.\n'
                              'تُخصم من رصيد المدفوعات، وأي عجز يُسجَّل مديونية عليك.',
                            ),
                          if (needsReason)
                            TextField(
                              maxLength: 1000,
                              onChanged: (value) =>
                                  refreshDialog(() => reason = value),
                              decoration: const InputDecoration(
                                labelText: 'سبب القرار',
                                border: OutlineInputBorder(),
                              ),
                            ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('رجوع'),
                      ),
                      FilledButton(
                        onPressed: needsReason && reason.trim().isEmpty
                            ? null
                            : () => Navigator.pop(dialogContext, true),
                        child: const Text('تأكيد القرار'),
                      ),
                    ],
                  ),
                ),
              ),
            ) ??
            false;
        if (!confirmed) return;
        await VendorWorkspace.instance.client.post(
          '/api/v3/seller/fulfillment-requests/${portion['id']}/decision',
          data: {
            'action': action,
            if (needsReason) 'reason': reason.trim(),
            if (action == 'cancel') 'penalty_revision': penalty['revision'],
          },
        );
        await widget.onRefresh();
      });

  Future<void> proof(Map portion) => run(() async {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf', 'mp4'],
          allowMultiple: false,
          withReadStream: true,
        );
        if (result == null || result.files.isEmpty) return;
        final file = result.files.single;
        if (file.size > 10 * 1024 * 1024) {
          throw const _ProofInputException(
              'حجم إثبات التسليم يجب ألا يتجاوز 10 ميجابايت.');
        }
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('تأكيد التسليم'),
            content: Text(file.name),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('رجوع'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('إرفاق الإثبات وتأكيد التسليم'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        final upload = file.readStream != null
            ? MultipartFile.fromStream(() => file.readStream!, file.size,
                filename: file.name)
            : file.bytes != null
                ? MultipartFile.fromBytes(file.bytes!, filename: file.name)
                : file.path != null
                    ? await MultipartFile.fromFile(file.path!,
                        filename: file.name)
                    : throw const _ProofInputException(
                        'تعذر قراءة الملف؛ اختره مرة أخرى.');
        await VendorWorkspace.instance.client.post(
          '/api/v3/seller/fulfillment-requests/${portion['id']}/delivery-proof',
          data: FormData.fromMap({
            'proof': upload,
          }),
        );
        await widget.onRefresh();
      });

  @override
  Widget build(BuildContext context) {
    final summary = Map<String, dynamic>.from(
      widget.order['fulfillment_eligibility'],
    );
    final portions = summary['portions'] as List? ?? [];
    final lines = widget.order['order_details'] as List? ?? [];
    final address = widget.order['shipping_address_data'] as Map? ?? {};
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            if (busy) const LinearProgressIndicator(),
            if (summary['has_restrictions'] == true)
              VendorEligibilityLockCard(
                summary: summary,
                onRefresh: widget.onRefresh,
                margin: const EdgeInsets.only(bottom: 10),
              ),
            // Same order as the website: products and quantities, then the
            // decision and status, then the delivery stages, then delivery details.
            for (final portion in portions)
              _Block(
                children: [
                  for (final line in lines.where(
                    (line) => (portion['line_ids'] as List? ?? [])
                        .contains(line['id']),
                  ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 18, color: theme.hintColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${line['product_details']?['name'] ?? 'منتجك'}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          line['price_available'] == false
                              ? 'الكمية: ${line['qty']}'
                              : '${line['qty']} × ${money(line['price'])}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ]),
                    ),
                  // The lock card above already shows the amount.
                  if (summary['details_locked'] != true)
                    Row(children: [
                      const Expanded(child: Text('مستحقك')),
                      Text(
                        money(portion['amount']),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppDesign.foregroundAccent(theme.brightness),
                        ),
                      ),
                    ]),
                  if ((double.tryParse(
                              '${portion['vendor_shipping_amount']}') ??
                          0) >
                      0)
                    Text(
                      '${money(portion['vendor_merchandise_amount'])} منتجات + ${money(portion['vendor_shipping_amount'])} شحن',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall,
                    ),
                  if (portion['can_request_unlock'] == true) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: busy ? null : () => unlock(portion),
                      icon: const Icon(Icons.lock_open, size: 18),
                      label: const Text('أضف المنتج لمساحة إعلانية'),
                    ),
                    if (summary['has_restrictions'] != true)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const SellerPackageScreen(),
                                  ),
                                );
                                await widget.onRefresh();
                              },
                        child: const Text('اختيار باقة'),
                      ),
                  ] else ...[
                    const SizedBox(height: 12),
                    _FulfillmentSteps(
                      status: '${portion['status']}',
                      statusLabel: portion['status_label']?.toString(),
                    ),
                    if (portion['decision_reason'] != null)
                      Text('السبب: ${portion['decision_reason']}'),
                    if (portion['penalty'] is Map)
                      Text(
                        'الغرامة المسجلة: ${money(portion['penalty']['assessed_amount'])}',
                      ),
                    if (portion['delivery_proof_required'] == true) ...[
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: busy ? null : () => proof(portion),
                        icon: const Icon(Icons.attach_file, size: 18),
                        label: const Text('إرفاق إثبات التسليم'),
                      ),
                      Text(
                        'صورة أو PDF أو MP4 حتى 10 ميجابايت',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    _actions(portion),
                  ],
                ],
              ),
            if (summary['details_locked'] != true)
              _Block(
                children: [
                  Row(children: [
                    Icon(Icons.person_outline,
                        size: 18, color: theme.hintColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${address['contact_person_name'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${address['phone'] ?? ''}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.location_on_outlined,
                        size: 18, color: theme.hintColor),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${address['address'] ?? ''}')),
                  ]),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _actions(Map portion) {
    final actions = portion['actions'] as List? ?? [];
    if (actions.isEmpty) return const SizedBox.shrink();
    final others = actions.where((action) => action != 'accept').map(
      (action) {
        final destructive = action == 'reject' || action == 'cancel';
        return OutlinedButton(
          style: destructive
              ? OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error)
              : null,
          onPressed: busy ? null : () => decide(portion, '$action'),
          child: Text(labels[action] ?? '$action'),
        );
      },
    ).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: actions.contains('accept')
          ? Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppDesign.success,
                      foregroundColor: Colors.white),
                  onPressed: busy ? null : () => decide(portion, 'accept'),
                  child: Text(labels['accept']!, textAlign: TextAlign.center),
                ),
              ),
              for (final button in others) ...[
                const SizedBox(width: 8),
                button,
              ],
            ])
          : Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: others,
            ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
}

class _FulfillmentSteps extends StatelessWidget {
  const _FulfillmentSteps({required this.status, this.statusLabel});

  final String status;
  final String? statusLabel;
  static const steps = {
    'available': 'مراجعة',
    'preparing': 'تجهيز',
    'ready': 'جاهز',
    'shipping': 'شحن',
    'delivered': 'تسليم',
  };

  @override
  Widget build(BuildContext context) {
    final current = steps.keys.toList().indexOf(
          status == 'accepted' ? 'preparing' : status,
        );
    if (current < 0) return Text(statusLabel ?? status);
    final theme = Theme.of(context);
    final active = AppDesign.foregroundAccent(theme.brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, label) in steps.values.indexed)
          Expanded(
            child: Semantics(
              selected: index == current,
              child: Column(children: [
                ExcludeSemantics(
                  child: Icon(
                    index < current
                        ? Icons.check_circle
                        : index == current
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                    size: 20,
                    color:
                        index <= current ? active : theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: index == current ? FontWeight.w800 : null,
                    color: index == current ? active : null,
                  ),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
