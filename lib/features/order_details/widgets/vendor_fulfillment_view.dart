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
                  child: Text('${quote['extra_count']}' == '0' ? 'أضف المنتج وافتح الطلب' : 'أضف المساحة وافتح الطلب'),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'طلب #${widget.order['id']}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (busy) const LinearProgressIndicator(),
            if (summary['has_restrictions'] == true)
              VendorEligibilityLockCard(
                summary: summary,
                onRefresh: widget.onRefresh,
              ),
            // Same order as the website: products and quantities, then the
            // decision and status, then the delivery stages, then delivery details.
            for (final portion in portions)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in lines.where(
                        (line) => (portion['line_ids'] as List? ?? [])
                            .contains(line['id']),
                      ))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: Text(
                            '${line['product_details']?['name'] ?? 'منتجك'}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'الكمية: ${line['qty']}'
                            '${line['price_available'] == false ? '' : ' — سعر التوريد: ${money(line['price'])}'}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ),
                      const Divider(),
                      Row(children: [
                        Expanded(
                          child: Text(
                            portion['vendor_merchandise_amount'] != null
                                ? 'مستحقك: ${money(portion['amount'])} (${money(portion['vendor_merchandise_amount'])} منتجات + ${money(portion['vendor_shipping_amount'])} شحن)'
                                : 'مستحقك: ${money(portion['amount'])}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ]),
                      if (portion['can_request_unlock'] == true) ...[
                        FilledButton.icon(
                          onPressed: busy ? null : () => unlock(portion),
                          icon: const Icon(Icons.lock_open),
                          label: const Text('أضف المنتج لمساحة إعلانية'),
                        ),
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const SellerPackageScreen(),
                                    ),
                                  );
                                  await widget.onRefresh();
                                },
                          child: const Text('اختيار باقة'),
                        ),
                      ] else ...[
                        if ((portion['actions'] as List? ?? [])
                            .contains('accept'))
                          _AcceptOrderPrompt(
                            amount: money(portion['amount']),
                            label: labels['accept']!,
                            onAccept:
                                busy ? null : () => decide(portion, 'accept'),
                          ),
                        for (final action in (portion['actions'] as List? ?? [])
                            .where((action) => action != 'accept'))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => decide(portion, '$action'),
                              child: Text(labels[action] ?? '$action'),
                            ),
                          ),
                        const SizedBox(height: 10),
                        _FulfillmentSteps(
                          status: '${portion['status']}',
                          statusLabel: portion['status_label']?.toString(),
                        ),
                        if (portion['delivery_proof_required'] == true) ...[
                          const SizedBox(height: 12),
                          const Text('إثبات التسليم: صورة أو PDF أو فيديو MP4 حتى 10 ميجابايت.'),
                          FilledButton.icon(
                            onPressed: busy ? null : () => proof(portion),
                            icon: const Icon(Icons.attach_file),
                            label: const Text('إرفاق إثبات التسليم'),
                          ),
                        ],
                        if (portion['decision_reason'] != null)
                          Text('السبب: ${portion['decision_reason']}'),
                        if (portion['penalty'] is Map)
                          Text(
                            'الغرامة المسجلة: ${money(portion['penalty']['assessed_amount'])}',
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            if (summary['details_locked'] != true)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('بيانات التسليم', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('${address['contact_person_name'] ?? ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text('${address['phone'] ?? ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text('${address['address'] ?? ''}', style: const TextStyle(fontSize: 15, height: 1.6)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FulfillmentSteps extends StatelessWidget {
  const _FulfillmentSteps({required this.status, this.statusLabel});

  final String status;
  final String? statusLabel;
  static const steps = {
    'available': 'مراجعة الطلب',
    'preparing': 'قبول وتجهيز',
    'ready': 'جاهز للتسليم',
    'shipping': 'قيد الشحن',
    'delivered': 'تم التسليم',
  };

  @override
  Widget build(BuildContext context) {
    final current = steps.keys.toList().indexOf(
      status == 'accepted' ? 'preparing' : status,
    );
    if (current < 0) return Text(statusLabel ?? status);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('مراحل تنفيذ الطلب', style: TextStyle(fontWeight: FontWeight.w700)),
        for (final (index, label) in steps.values.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              selected: index == current,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      index < current
                          ? Icons.check_circle_outline
                          : index == current
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                      size: 18,
                      color: index <= current
                          ? AppDesign.foregroundAccent(theme.brightness)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: index == current
                          ? const TextStyle(fontWeight: FontWeight.w700)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}


/// Call to action shown while a portion waits for the vendor's acceptance.
class _AcceptOrderPrompt extends StatelessWidget {
  final String amount;
  final String label;
  final VoidCallback? onAccept;
  const _AcceptOrderPrompt(
      {required this.amount, required this.label, this.onAccept});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF11875D).withValues(alpha: .08),
          border: Border.all(
              color: const Color(0xFF11875D).withValues(alpha: .35)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            'قم بقبول الطلب لإضافة مستحقاته إلى حسابك',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(amount,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xFF11875D),
                  fontSize: 28,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF11875D),
                minimumSize: const Size.fromHeight(50)),
            onPressed: onAccept,
            icon: const Icon(Icons.check_circle_rounded),
            label: Text(label,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}
