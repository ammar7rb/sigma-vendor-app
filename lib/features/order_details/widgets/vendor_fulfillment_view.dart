import 'package:dio/dio.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:file_picker/file_picker.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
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
  // Only needed for a restricted order: whether a package is running, and the
  // cost of placing each restricted portion in a space.
  bool? subscribed;
  final Map<Object?, Map<String, dynamic>> quotes = {};
  int _accessSerial = 0;

  @override
  void initState() {
    super.initState();
    loadAccess();
  }

  @override
  void didUpdateWidget(covariant VendorFulfillmentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.order, widget.order)) loadAccess();
  }

  Future<void> loadAccess() async {
    final summary = widget.order['fulfillment_eligibility'];
    if (summary is! Map || summary['has_restrictions'] != true) return;
    final serial = ++_accessSerial;
    final client = VendorWorkspace.instance.client;
    var active = false;
    try {
      active = await _hasActiveSubscription(client);
    } catch (error) {
      if (serial == _accessSerial) message(error);
    }
    final found = active
        ? await _loadUnlockQuotes(client, summary)
        : <Object?, Map<String, dynamic>>{};
    if (!mounted || serial != _accessSerial) return;
    setState(() {
      subscribed = active;
      quotes
        ..clear()
        ..addAll(found);
    });
  }

  Future<bool> _hasActiveSubscription(DioClient client) async {
    final response =
        await client.get(AppConstants.sellerDashboardOverviewUri);
    final data = response.data;
    return data is Map &&
        data['account_overview'] is Map &&
        (data['account_overview']['subscription'] is Map) &&
        data['account_overview']['subscription']['active'] == true;
  }

  Future<Map<Object?, Map<String, dynamic>>> _loadUnlockQuotes(
      DioClient client, Map summary) async {
    final found = <Object?, Map<String, dynamic>>{};
    for (final portion in summary['portions'] as List? ?? []) {
      if (portion is! Map || portion['can_request_unlock'] != true) continue;
      try {
        final response = await client.get(
            '/api/v3/seller/fulfillment-requests/${portion['id']}/unlock-quote');
        if (response.data is Map && response.data['quote'] is Map) {
          found[portion['id']] =
              Map<String, dynamic>.from(response.data['quote']);
        }
      } catch (_) {
        // The button still works and shows the server's reason on tap.
      }
    }
    return found;
  }

  static const labels = {
    'accept': 'قبول الطلب',
    'reject': 'رفض الطلب',
    'preparing': 'بدء التجهيز',
    'ready': 'جاهز للتسليم للشحن',
    'shipping': 'بدء الشحن',
    'cancel': 'إلغاء الطلب',
  };
  String _penaltyBasis(Map penalty) {
    if (penalty['enabled'] == false) return '';
    if (penalty['mode'] == 'fixed') return ' (مبلغ ثابت بالجنيه)';
    if (penalty['mode'] != 'percentage') return '';
    final rate = num.tryParse('${penalty['percentage']}');
    if (rate == null || !rate.isFinite || rate < 0 || rate > 100) return '';
    final label = rate == rate.truncate() ? rate.toInt() : rate;
    return ' (النسبة $label٪)';
  }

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
        if (response.data is! Map || response.data['quote'] is! Map) {
          throw const _ProofInputException(
              'تعذر قراءة عرض فك التقييد؛ حدّث التفاصيل وحاول مجددًا.');
        }
        final quote = Map<String, dynamic>.from(response.data['quote']);
        if (quote['already_unlocked'] == true) {
          await widget.onRefresh();
          return;
        }
        if (!mounted) return;
        // The server takes what the payments balance covers and records the
        // rest as extra-space debt; the vendor asked for no confirmation step.
        await VendorWorkspace.instance.client.post(
          '/api/v3/seller/fulfillment-requests/${portion['id']}/unlock',
          data: {'token': quote['token']},
        );
        if (mounted && '${quote['extra_count']}' != '0') {
          final debt = double.tryParse('${quote['debt']}') ?? 0;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
            [
              'خُصم ${money(quote['wallet_debit'])} من المدفوعات',
              if (debt > 0) 'و${money(debt)} مديونية',
            ].join(' '),
            textDirection: TextDirection.rtl,
          )));
        }
        await widget.onRefresh();
      });

  Future<void> decide(Map portion, String action) => run(() async {
        final rawPenalty = portion['cancellation_preview'];
        final penalty = rawPenalty is Map ? rawPenalty : const <String, dynamic>{};
        final needsReason = action == 'reject' || action == 'cancel';
        final reason =
            await _showDecisionDialog(portion, action, penalty, needsReason);
        if (reason == null) return;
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

  Future<String?> _showDecisionDialog(
      Map portion, String action, Map penalty, bool needsReason) {
    var reason = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, refreshDialog) => AlertDialog(
            title: Text(labels[action] ?? action),
            content: SingleChildScrollView(
              child: _buildDecisionContent(portion, action, penalty, needsReason,
                  (value) => refreshDialog(() => reason = value)),
            ),
            actions: _buildDecisionActions(dialogContext, needsReason, reason),
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionContent(Map portion, String action, Map penalty,
      bool needsReason, ValueChanged<String> onReasonChanged) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (action == 'accept')
          Text(
            'هتقبل الطلب ويبدأ تجهيزه. مستحقك منه: ${money(portion['amount'])}.',
          ),
        if (action == 'reject') const Text('اكتب سبب رفض الطلب.'),
        if (action == 'cancel') _buildPadding(),
        if (action == 'cancel')
          Text(
            'غرامة الإلغاء: ${money(penalty['assessed_amount'])}${_penaltyBasis(penalty)}.\n'
            'تُخصم من رصيد المدفوعات، وأي عجز يُسجَّل مديونية عليك.',
          ),
        if (needsReason)
          TextField(
            maxLength: 1000,
            onChanged: onReasonChanged,
            decoration: const InputDecoration(
              labelText: 'سبب القرار',
              border: OutlineInputBorder(),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildDecisionActions(
      BuildContext dialogContext, bool needsReason, String reason) {
    return [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('رجوع'),
      ),
      FilledButton(
        onPressed: needsReason && reason.trim().isEmpty
            ? null
            : () => Navigator.pop(dialogContext, reason.trim()),
        child: const Text('تأكيد القرار'),
      ),
    ];
  }

  Padding _buildPadding() {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        'هل أنت متأكد من إلغاء الطلب؟ ولا يمكن التراجع.',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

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
          builder: (dialogContext) => _buildFileAlertDialog(file, dialogContext),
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

  AlertDialog _buildFileAlertDialog(PlatformFile file, BuildContext dialogContext) {
    return AlertDialog(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = Map<String, dynamic>.from(
      widget.order['fulfillment_eligibility'],
    );
    final restricted = summary['has_restrictions'] == true;
    final portions = summary['portions'] as List? ?? [];
    final open = portions
        .where((portion) => portion['can_request_unlock'] != true)
        .toList();
    final lines = widget.order['order_details'] as List? ?? [];
    final theme = Theme.of(context);
    // With one portion its buttons sit under the delivery details.
    final single = open.length == 1 && summary['details_locked'] != true;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: _buildChildren(
              summary, restricted, portions, open, lines, theme, single),
        ),
      ),
    );
  }

  List<Widget> _buildChildren(
      Map<String, dynamic> summary,
      bool restricted,
      List<dynamic> portions,
      List<dynamic> open,
      List<dynamic> lines,
      ThemeData theme,
      bool single) {
    return [
      if (busy || (restricted && subscribed == null))
        const LinearProgressIndicator(),
      if (restricted && subscribed != null)
        _buildEligibilityCard(summary, portions),
      for (final portion in open)
        _buildPortionBlock(portion, lines, theme, single),
      if (summary['details_locked'] != true) _delivery(),
      if (single) _actions(open.first),
    ];
  }

  Widget _buildEligibilityCard(
      Map<String, dynamic> summary, List<dynamic> portions) {
    return VendorEligibilityLockCard(
      summary: summary,
      subscribed: subscribed!,
      onRefresh: () async {
        await widget.onRefresh();
        await loadAccess();
      },
      margin: const EdgeInsets.only(bottom: 10),
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final portion in portions.where(
              (portion) => portion['can_request_unlock'] == true))
            _unlockButton(portion),
        ],
      ),
    );
  }

  Widget _buildPortionBlock(
      Map portion, List<dynamic> lines, ThemeData theme, bool single) {
    return _Block(
      children: [
        ..._buildPortionLines(portion, lines),
        _buildPortionAmount(portion, theme),
        ..._buildPortionDetails(portion, theme),
        if (portion['delivery_proof_required'] == true)
          ..._buildProofSection(portion, theme),
        if (!single) _actions(portion),
      ],
    );
  }

  List<Widget> _buildPortionLines(Map portion, List<dynamic> lines) {
    return [
      for (final line in lines.where(
        (line) => (portion['line_ids'] as List? ?? []).contains(line['id']),
      ))
        _ProductLine(line: line as Map),
    ];
  }

  Widget _buildPortionAmount(Map portion, ThemeData theme) {
    return Row(children: [
      const Expanded(
          child: Text('مستحقك', style: TextStyle(fontWeight: FontWeight.w700))),
      Text(
        money(portion['amount']),
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppDesign.foregroundAccent(theme.brightness),
        ),
      ),
    ]);
  }

  List<Widget> _buildPortionDetails(Map portion, ThemeData theme) {
    return [
      if (portion['vendor_merchandise_amount'] != null) ...[
        _amountRow('المنتج', portion['vendor_merchandise_amount']),
        _amountRow('الشحن', portion['vendor_shipping_amount']),
      ],
      if (portion['status'] != 'available') ...[
        const SizedBox(height: 10),
        _FulfillmentSteps(
          status: '${portion['status']}',
          statusLabel: portion['status_label']?.toString(),
        ),
      ],
      if (portion['decision_reason'] != null)
        Text('السبب: ${portion['decision_reason']}'),
      if (portion['penalty'] is Map)
        Text(
          'الغرامة المسجلة: ${money(portion['penalty']['assessed_amount'])}',
        ),
    ];
  }

  List<Widget> _buildProofSection(Map portion, ThemeData theme) {
    return [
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
    ];
  }

  Widget _unlockButton(Map portion) {
    final quote = quotes[portion['id']];
    final buy = quote != null && '${quote['extra_count']}' != '0';
    return FilledButton.icon(
      onPressed: busy ? null : () => unlock(portion),
      icon: Icon(buy ? Icons.shopping_cart_outlined : Icons.grid_view_outlined,
          size: 18),
      label: Text(
          buy ? 'شراء مساحة إضافية' : 'أضف المنتج لمساحة إعلانية'),
    );
  }

  Widget _amountRow(String label, dynamic amount) => Row(children: [
        Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Text(money(amount), style: Theme.of(context).textTheme.bodySmall),
      ]);

  Widget _delivery() {
    final theme = Theme.of(context);
    final address = widget.order['shipping_address_data'] as Map? ?? {};
    final date = widget.order['shipping_assignment']?['expected_delivery_date'];
    const parts = {
      'city': '',
      'area': '',
      'district': '',
      'street': '',
      'building_number': 'مبنى ',
      'floor': 'دور ',
      'unit_number': 'وحدة ',
      'landmark': 'علامة مميزة: ',
    };
    final extra = [
      for (final part in parts.entries)
        if ('${address[part.key] ?? ''}'.trim().isNotEmpty)
          '${part.value}${address[part.key]}'
    ].join('، ');
    Widget row(IconData icon, String text, {bool bold = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _buildIconRow(icon, theme, text, bold),
        );
    return _Block(
      children: [
        row(Icons.event_outlined, 'ميعاد التسليم: ${date ?? 'غير محدد'}',
            bold: true),
        Divider(height: 14, color: theme.dividerColor),
        row(Icons.person_outline, '${address['contact_person_name'] ?? ''}',
            bold: true),
        row(Icons.phone_outlined, '\u200E${address['phone'] ?? ''}',
            bold: true),
        row(Icons.location_on_outlined, '${address['address'] ?? ''}'),
        if (extra.isNotEmpty) row(Icons.map_outlined, extra),
      ],
    );
  }

  Row _buildIconRow(IconData icon, ThemeData theme, String text, bool bold) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: theme.hintColor),
      const SizedBox(width: 8),
      Expanded(
          child: Text(text,
              style: bold
                  ? const TextStyle(fontWeight: FontWeight.w700)
                  : null)),
    ]);
  }

  Widget _actions(Map portion) {
    final actions = portion['actions'] as List? ?? [];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6),
      child: Row(children: [
        for (final (index, action) in actions.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: action == 'reject' || action == 'cancel'
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: BorderSide(
                            color: Theme.of(context).colorScheme.error),
                        foregroundColor: Theme.of(context).colorScheme.error),
                    onPressed: busy ? null : () => decide(portion, '$action'),
                    child: Text(labels[action] ?? '$action',
                        textAlign: TextAlign.center),
                  )
                : FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppDesign.success,
                        foregroundColor: Colors.white),
                    onPressed: busy ? null : () => decide(portion, '$action'),
                    child: Text(labels[action] ?? '$action',
                        textAlign: TextAlign.center),
                  ),
          ),
        ]
      ]),
    );
  }
}

class _ProductLine extends StatelessWidget {
  const _ProductLine({required this.line});
  final Map line;

  /// Full URL when the server sends one, otherwise the stored file name under
  /// the configured product folders.
  String? _image(BuildContext context) {
    final product = line['product_details'] as Map? ?? {};
    final full = product['thumbnail_full_url'];
    if (full is Map && '${full['path'] ?? ''}'.isNotEmpty) {
      return '${full['path']}';
    }
    final base = context.read<SplashController?>()?.configModel?.baseUrls;
    final thumbnail = '${product['thumbnail'] ?? ''}';
    if (thumbnail.isNotEmpty && thumbnail != 'def.png' && base != null) {
      return '${base.productThumbnailUrl}/$thumbnail';
    }
    final images = product['images'] as List? ?? [];
    if (images.isNotEmpty && images.first != 'def.png' && base != null) {
      return '${base.productImageUrl}/${images.first}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = _image(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 64,
            height: 64,
            color: theme.hintColor.withValues(alpha: .1),
            child: image == null
                ? Icon(Icons.image_outlined, color: theme.hintColor)
                : CustomImageWidget(image: image, width: 64, height: 64),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${line['product_details']?['name'] ?? 'منتجك'}',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('الكمية المطلوبة: ${line['qty']}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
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

/// The delivery stages, named exactly as on the website.
const fulfillmentStages = {
  'available': 'مراجعة الطلب',
  'preparing': 'قبول وتجهيز',
  'ready': 'جاهز للتسليم',
  'shipping': 'قيد الشحن',
  'delivered': 'تم التسليم',
};

class _FulfillmentSteps extends StatelessWidget {
  const _FulfillmentSteps({required this.status, this.statusLabel});

  final String status;
  final String? statusLabel;
  static const steps = fulfillmentStages;

  @override
  Widget build(BuildContext context) {
    final current = steps.keys.toList().indexOf(
          status == 'accepted' ? 'preparing' : status,
        );
    if (current < 0) return Text(statusLabel ?? status);
    final theme = Theme.of(context);
    final active = AppDesign.foregroundAccent(theme.brightness);
    return _buildCheckCircleRow(current, active, theme);
  }

  Row _buildCheckCircleRow(int current, Color active, ThemeData theme) {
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
