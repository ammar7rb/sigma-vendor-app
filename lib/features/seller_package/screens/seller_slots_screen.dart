import 'package:flutter/material.dart';

import 'package:sixvalley_vendor_app/features/seller_package/widgets/saved_advertisement_tile.dart';
import 'package:uuid/uuid.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_extra_ads_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';

class SellerSlotsScreen extends StatefulWidget {
  final Future<void> Function(int slotId, String token)? openProductForm;
  final bool embedded;
  const SellerSlotsScreen(
      {super.key, this.openProductForm, this.embedded = false});
  @override
  State<SellerSlotsScreen> createState() => _SellerSlotsScreenState();
}

class _SellerSlotsScreenState extends State<SellerSlotsScreen> {
  Map<String, dynamic>? data;
  String? error;
  bool busy = false;
  String search = '';
  final Map<int, String> tokens = {};
  bool get ar => Localizations.localeOf(context).languageCode == 'ar';
  String tr(String arabic, String english) => ar ? arabic : english;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await VendorWorkspace.instance.client
          .get('/api/v3/seller/packages/slots');
      if (mounted) {
        setState(() {
          data = Map<String, dynamic>.from(response.data);
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    }
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      await load();
    } catch (e) {
      if (mounted) setState(() => error = financeError(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> create(Map slot) async {
    final id = (slot['id'] as num).toInt();
    final token = tokens.putIfAbsent(id, () => const Uuid().v4());
    await VendorWorkspace.instance.client.post(
        '/api/v3/seller/packages/slots/$id/reserve',
        data: {'reservation_token': token});
    if (!mounted) return;
    try {
      if (widget.openProductForm != null) {
        await widget.openProductForm!(id, token);
      } else {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => AddProductTabView(
                    fromHome: false, slotId: id, slotReservationToken: token)));
      }
    } finally {
      tokens.remove(id);
    }
  }

  Future<void> assign(Map slot, int? productId) async {
    await VendorWorkspace.instance.client
        .post('/api/v3/seller/packages/slots/${slot['id']}', data: {
      'product_id': productId,
      'slot_revision': slot['assignment_revision'] ?? 0
    });
  }

  Future<void> choose(Map slot) async {
    final products = (data?['products'] as List? ?? [])
        .where((p) => p['id'] != slot['product_id'])
        .toList();
    final selected = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
            child: SizedBox(
                height: MediaQuery.sizeOf(context).height * .65,
                child: ListView(padding: const EdgeInsets.all(20), children: [
                  Text(tr('اختر منتجًا محفوظًا', 'Choose a saved product'),
                      style: Theme.of(context).textTheme.titleLarge),
                  for (final p in products)
                    ListTile(
                        title: Text('${p['name']}'),
                        onTap: () =>
                            Navigator.pop(context, (p['id'] as num).toInt())),
                  if (products.isEmpty)
                    Text(tr('لا توجد منتجات أخرى.', 'No other products.'))
                ]))));
    if (selected != null) await perform(() => assign(slot, selected));
  }

  Future<void> remove(Map slot) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(tr('إزالة من المساحة؟', 'Remove from slot?')),
                content: Text(tr(
                    'يتوقف الإعلان وتبقى بيانات المنتج محفوظة. لا تتغير نهاية المساحة.',
                    'The advertisement stops. The product is kept and slot expiry stays unchanged.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(tr('رجوع', 'Back'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(tr('إزالة', 'Remove')))
                ]));
    if (yes == true) await perform(() => assign(slot, null));
  }

  Future<void> buyExtra() async {
    final response =
        await VendorWorkspace.instance.client.get('/api/v3/seller/packages');
    final overview = SellerPackageOverviewModel.fromJson(
        Map<String, dynamic>.from(response.data));
    if (!mounted) return;
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SellerExtraAdsScreen(
                subscription: data?['subscription'] == null
                    ? null
                    : Map<String, dynamic>.from(data!['subscription']),
                overview: overview)));
  }

  @override
  Widget build(BuildContext context) {
    final slots = data?['slots'] as List? ?? [];
    final cycle = data?['subscription'] as Map?;
    final capacity = data?['capacity'] as Map? ?? {};
    final settings = data?['extra_settings'] as Map? ?? {};
    final assigned =
        slots.map((slot) => slot['product']?['id']).whereType<num>().toSet();
    final saved = (data?['products'] as List? ?? [])
        .where((product) =>
            !assigned.contains(product['id']) &&
            '${product['name']}'.toLowerCase().contains(search.toLowerCase()))
        .toList();
    final body = data == null && error == null
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: RefreshIndicator(
                    onRefresh: load,
                    child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // Bottom room so the floating action never covers a card.
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        children: [
                          if (busy) const LinearProgressIndicator(),
                          if (error != null) ...[
                            Text(error!,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error)),
                            TextButton(
                                onPressed: load,
                                child: Text(tr('إعادة المحاولة', 'Retry')))
                          ],
                          summaryCard(cycle, capacity),
                          if (settings['enabled'] == true)
                            extraSlotCard(settings),
                          const SizedBox(height: 12),
                          for (final raw in slots)
                            slotCard(Map<String, dynamic>.from(raw)),
                          if (saved.isNotEmpty || search.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            VendorTintCard(
                              color: Theme.of(context).colorScheme.primary,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  VendorBlockCell(
                                    icon: Icons.bookmarks_outlined,
                                    label: tr('إعلاناتك المحفوظة',
                                        'Saved advertisements'),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 0, 12, 12),
                                    child: TextField(
                                        key: const ValueKey('saved-ad-search'),
                                        onChanged: (value) =>
                                            setState(() => search = value),
                                        decoration: InputDecoration(
                                            isDense: true,
                                            prefixIcon:
                                                const Icon(Icons.search),
                                            hintText: tr('بحث', 'Search'))),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final product in saved)
                              SavedAdvertisementTile(
                                  data: Map<String, dynamic>.from(product),
                                  onReturn: load),
                          ],
                        ]))));
    if (widget.embedded) return body;
    return Scaffold(
      appBar: VendorFinanceAppBar(
          title: tr('المساحات الإعلانية', 'Advertising slots')),
      body: body,
    );
  }

  static const packageColor = Color(0xFF7C4DFF);

  Widget summaryCard(Map? cycle, Map capacity) {
    final total = (capacity['total'] as num?)?.toInt() ?? 0;
    final used = (capacity['used'] as num?)?.toInt() ?? 0;
    Future<void> openPackages() async {
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => const SellerPackageScreen()));
      await load();
    }

    return VendorTintCard(
        color: packageColor,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          VendorBlockCell(
              icon: Icons.workspace_premium_outlined,
              label: cycle?['expires_at'] == null
                  ? tr('الباقة', 'Package')
                  : '${tr('حتى', 'Until')} ${financeDate(context, cycle!['expires_at'])}',
              value:
                  '${cycle?['package_name'] ?? tr('لا اشتراك مدفوع', 'No paid subscription')}',
              trailing: Text(
                  cycle == null
                      ? tr('اشترك', 'Subscribe')
                      : tr('الاشتراك', 'Subscription'),
                  style: const TextStyle(
                      color: packageColor, fontWeight: FontWeight.w700)),
              onTap: openPackages),
          if (total > 0) ...[
            VendorBlockCell(
                icon: Icons.grid_view_outlined,
                label: tr('المساحات المستخدمة', 'Used spaces'),
                value: tr('$used من $total', '$used of $total')),
            Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                        color: packageColor,
                        backgroundColor: packageColor.withValues(alpha: .18),
                        value: (used / total).clamp(0, 1).toDouble(),
                        minHeight: 8))),
          ],
        ]));
  }

  Widget extraSlotCard(Map settings) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: VendorTintCard(
          color: const Color(0xFFEF6C00),
          child: VendorBlockCell(
              icon: Icons.dashboard_outlined,
              label: tr('مساحة إضافية', 'Additional slot'),
              value: settings['unit_price'] == null
                  ? null
                  : financeMoney(context, settings['unit_price']),
              trailing: FilledButton(
                  onPressed: busy || data?['can_buy_extra'] != true
                      ? null
                      : () => perform(buyExtra),
                  child: Text(tr('شراء', 'Buy'))))));

  Widget slotCard(Map<String, dynamic> slot) {
    final state = slot['capacity_status'];
    final product = slot['product'] as Map?;
    final stats = slot['statistics'] as Map?;
    final editable = slot['editable'] == true;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: Theme.of(context).hintColor, fontSize: 13);
    final stateLabel = {
          'available': tr('متاحة', 'Available'),
          'reserved': tr('غير مكتملة', 'Unfinished'),
          'occupied': tr('نشط', 'Active'),
          'expired': tr('منتهية', 'Expired')
        }[state] ??
        '$state';
    final stateColor = {
          'available': scheme.primary,
          'reserved': AppDesign.warning,
          'occupied': AppDesign.success,
          'expired': scheme.error,
        }[state] ??
        scheme.primary;
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: VendorTintCard(
          color: stateColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(
                            '${tr('المساحة', 'Slot')} ${slot['position']}${slot['extra_ad_purchase_id'] == null ? '' : ' · ${tr('إضافية', 'Extra')}'}',
                            style: Theme.of(context).textTheme.titleSmall)),
                    Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                            color: stateColor.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(stateLabel,
                            style: TextStyle(
                                color: stateColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700))),
                  ]),
                  Text(
                      '${tr('حتى', 'Until')} ${financeDate(context, slot['expires_at'])}',
                      style: muted),
                  if (product != null) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: product['thumbnail_url'] != null
                              ? Image.network('${product['thumbnail_url']}',
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.square(
                                          dimension: 64,
                                          child: Icon(Icons.image_outlined)))
                              : const SizedBox.square(
                                  dimension: 64,
                                  child: Icon(Icons.image_outlined))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('${product['name']}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall),
                            Text(
                                '${financeMoney(context, product['unit_price'])} · ${tr('المخزون', 'Stock')} ${product['current_stock'] ?? 0}'),
                            Text(
                                '${product['product_view_count'] ?? 0} ${tr('مشاهدة', 'views')} · ${stats?['visits'] ?? '—'} ${tr('زيارة', 'visits')} · ${stats?['orders'] ?? '—'} ${tr('طلب', 'orders')}',
                                style: muted),
                          ])),
                    ]),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      IconButton(
                          tooltip: tr('عرض الإعلان', 'View advertisement'),
                          icon: const Icon(Icons.visibility_outlined),
                          onPressed: busy
                              ? null
                              : () => perform(() => openSavedAdvertisement(
                                  context,
                                  Map<String, dynamic>.from(product)))),
                      IconButton(
                          tooltip: tr('تعديل', 'Edit'),
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: busy
                              ? null
                              : () => perform(() => openSavedAdvertisement(
                                  context, Map<String, dynamic>.from(product),
                                  edit: true))),
                      if (editable)
                        IconButton(
                            tooltip:
                                tr('حذف من المساحة', 'Remove from slot'),
                            icon: Icon(Icons.delete_outline,
                                color: scheme.error),
                            onPressed: busy ? null : () => remove(slot)),
                    ]),
                  ],
                  if (editable && (state == 'reserved' || product == null)) ...[
                    const SizedBox(height: 10),
                    if (state == 'reserved')
                      OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => perform(() async {
                                    await VendorWorkspace.instance.client.post(
                                        '/api/v3/seller/packages/slots/${slot['id']}/cancel-reservation');
                                    tokens.remove(slot['id']);
                                  }),
                          child: Text(tr('إلغاء الإضافة', 'Cancel addition')))
                    else
                      Row(children: [
                        if (state == 'available') ...[
                          Expanded(
                              child: FilledButton(
                                  onPressed: busy
                                      ? null
                                      : () => perform(() => create(slot)),
                                  child:
                                      Text(tr('إضافة منتج', 'Add product')))),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                            child: OutlinedButton(
                                onPressed: busy ? null : () => choose(slot),
                                child: Text(tr('منتج محفوظ', 'Saved product')))),
                      ]),
                  ],
                ]))));
  }
}
