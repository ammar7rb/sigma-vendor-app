import 'dart:async';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_support_thread_screen.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';
import 'package:url_launcher/url_launcher.dart';

class VendorInboxScreen extends StatefulWidget {
  final bool messages;
  final bool embedded;

  /// Shows only order alerts. Otherwise the notification list leaves them out,
  /// because orders have their own button.
  final bool ordersOnly;

  /// A suspended vendor reaches notifications only, without the add-product action.
  final bool suspended;
  const VendorInboxScreen(
      {super.key,
      this.messages = false,
      this.embedded = false,
      this.ordersOnly = false,
      this.suspended = false});
  @override
  State<VendorInboxScreen> createState() => _VendorInboxScreenState();
}

class _VendorInboxScreenState extends State<VendorInboxScreen> {
  final workspace = VendorWorkspace.instance;
  String? error;
  Timer? _messagePoller;

  /// Notifications shown as "new" during this visit. Opening the page reads
  /// them on the server, like the website, so the highlight lives only here.
  final Set<String> fresh = {};
  final Set<String> _requested = {};
  bool get _readsOnOpen => !widget.messages && !widget.ordersOnly;
  @override
  void initState() {
    super.initState();
    workspace.refresh().then((_) => _readVisible());
    _messagePoller = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        workspace.refresh().then((_) => _readVisible());
      }
    });
  }

  Future<void> _readVisible() async {
    if (!mounted || !_readsOnOpen) return;
    final unread = [
      for (final raw in workspace.inbox?['notifications'] as List? ?? const [])
        if (raw is Map &&
            raw['kind'] == 'notification' &&
            raw['unread'] == true &&
            !_requested.contains('${raw['id']}'))
          Map<String, dynamic>.from(raw)
    ];
    if (unread.isEmpty) return;
    setState(() {
      for (final item in unread) {
        _requested.add('${item['id']}');
        fresh.add('${item['kind']}:${item['id']}');
      }
    });
    try {
      for (final item in unread) {
        await workspace.client.post('/api/v3/seller/inbox/read',
            data: {'kind': item['kind'], 'id': '${item['id']}'});
      }
    } catch (_) {
      // Unread items stay unread on the server and are retried on the next poll.
      for (final item in unread) {
        _requested.remove('${item['id']}');
      }
      return;
    }
    await workspace.refresh();
  }

  @override
  void dispose() {
    _messagePoller?.cancel();
    super.dispose();
  }

  String text(String key) => getTranslated(key, context) ?? key;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded
            ? null
            : _buildSuspendedCustomAppBarWidget(),
        body: AnimatedBuilder(
            animation: workspace,
            builder: (context, _) {
              final data = workspace.inbox;
              if (data == null) {
                if (workspace.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                    child: FilledButton(
                        onPressed: workspace.refresh,
                        child: Text(text('retry'))));
              }
              final items = (data[widget.messages ? 'threads' : 'notifications']
                          as List? ??
                      [])
                  .cast<Map>()
                  .where((item) =>
                      widget.messages ||
                      (item['kind'] == 'order_alert') == widget.ordersOnly)
                  .toList();
              return RefreshIndicator(
                  onRefresh: workspace.refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: AppDesign.pagePadding,
                    children: [
                      if (error != null)
                        Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(error!,
                                style:
                                    const TextStyle(color: AppDesign.danger))),
                      if (items.isEmpty)
                        Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(text('vendor_inbox_empty'),
                                textAlign: TextAlign.center)),
                      for (final raw in items)
                        widget.messages
                            ? Card(
                                child: ListTile(
                                    title: Text('${raw['title']}'),
                                    subtitle: Text('${raw['body']}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
                                    trailing: (raw['unread_count'] ?? 0) > 0
                                        ? Badge(
                                            backgroundColor: AppDesign.success,
                                            label: Text('${raw['unread_count']}'))
                                        : const Icon(Icons.chevron_right),
                                    onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                VendorSupportThreadScreen(
                                                    id: raw['id'])))))
                            : _item(Map<String, dynamic>.from(raw)),
                    ],
                  ));
            }),
      );

  CustomAppBarWidget _buildSuspendedCustomAppBarWidget() {
    return CustomAppBarWidget(
    addProductButton: !widget.suspended,
    title: text(widget.messages
        ? 'administration_messages'
        : widget.ordersOnly
            ? 'order_notifications'
            : 'notification'));
  }

  Widget _item(Map<String, dynamic> item) {
    final key = '${item['kind']}:${item['id']}';
    return Card(
        margin: const EdgeInsets.only(top: 16),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                      child: Text('${item['title'] ?? ''}',
                          style: Theme.of(context).textTheme.titleMedium)),
                  if (fresh.contains(key) ||
                      (!_readsOnOpen && item['unread'] == true))
                    Badge(
                        backgroundColor: AppDesign.danger,
                        label: Text(text('new')))
                ]),
                if (item['order_reference'] != null)
                  Text('${text('order_id')}: ${item['order_reference']}'),
                const SizedBox(height: 8),
                Text('${item['body'] ?? ''}'),
                const SizedBox(height: 8),
                Text(financeDate(context, item['created_at']),
                    style: Theme.of(context).textTheme.bodySmall),
                for (final file in (item['attachments'] as List? ?? []))
                  TextButton(
                      onPressed: () async {
                        final uri = Uri.tryParse('${file['url']}');
                        if (uri != null &&
                            ['https', 'http'].contains(uri.scheme)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                      child: Text('${file['name']}')),
                Wrap(spacing: 8, children: [
                  if (item['kind'] == 'order_alert')
                    TextButton(
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => OrderDetailsScreen(
                                      orderId: int.tryParse('${item['id']}'),
                                      accessToken:
                                          int.tryParse('${item['id']}') == null
                                              ? '${item['id']}'
                                              : null)));
                          // Opening the order clears its alert on the server.
                          workspace.refresh();
                        },
                        child: Text(text('view_order'))),
                ]),
              ],
            )));
  }
}
