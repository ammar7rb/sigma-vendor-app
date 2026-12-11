import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:sixvalley_vendor_app/features/order_details/widgets/vendor_eligibility_view.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';

class OrderWidget extends StatefulWidget {
  final Order orderModel;
  final int? index;
  const OrderWidget({super.key, required this.orderModel, this.index});

  @override
  State<OrderWidget> createState() => _OrderWidgetState();
}

class _OrderWidgetState extends State<OrderWidget> {
  final tooltipController = JustTheController();

  @override
  Widget build(BuildContext context) {
    if (widget.orderModel.fulfillmentEligibility?['has_restrictions'] == true) {
      final summary = widget.orderModel.fulfillmentEligibility!;
      final overview = context.watch<WalletController?>()?.dashboardOverview;
      final subscribed =
          overview?['account_overview']?['subscription']?['active'] == true;
      void open() => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  OrderDetailsScreen(orderId: widget.orderModel.id)));
      return VendorEligibilityLockCard(
        summary: summary,
        subscribed: subscribed,
        title:
            'طلب ${widget.orderModel.maskedOrderReference ?? '#${widget.orderModel.id}'}',
        // A fully restricted order has nothing to open without a space.
        onTap: summary['details_locked'] == true ? null : open,
        action: FilledButton(
            onPressed: open, child: const Text('إضافة المنتج لمساحة')),
      );
    }
    if (widget.orderModel.detailsLocked) {
      return _lockedOrderCard(context);
    }

    final order = widget.orderModel;
    final theme = Theme.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final muted = TextStyle(color: theme.hintColor, fontSize: 12.5);
    final due = (order.editDueAmount ?? 0) > 0;
    final created = DateTime.tryParse('${order.createdAt}')?.toLocal();
    String money(double value) => PriceConverter.convertPrice(context, value);
    final (status, statusColor) = _status(context, order, arabic);
    final goods = order.totalProductPrice;
    final lines = order.orderDetails ?? const [];
    final city = order.shippingAddressData?.city;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMedium),
            side: BorderSide(color: theme.dividerColor)),
        child: InkWell(
          onTap: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => OrderDetailsScreen(
                        orderId: order.id,
                        accessToken: order.restrictedAccessToken)));
            if (!context.mounted) return;
            final orders = context.read<OrderController>();
            await orders.getOrderList(
                context, 1, orders.orderType, orders.filterModel);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Order number on one side, what the vendor earns on the other.
              Container(
                color: theme.colorScheme.primary.withValues(alpha: .07),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${order.maskedOrderReference ?? '#${order.id}'}${order.orderType == 'POS' ? ' (POS)' : ''}${order.editedStatus == 1 ? ' · ${getTranslated('edited', context)}' : ''}',
                              style: robotoBold.copyWith(
                                  fontSize: Dimensions.fontSizeLarge)),
                          if (created != null)
                            Text(
                                DateFormat.MMMd(Localizations.localeOf(context)
                                        .languageCode)
                                    .add_jm()
                                    .format(created),
                                style: muted),
                        ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(arabic ? 'مستحقك' : 'Your amount', style: muted),
                    Text(money(order.orderAmount ?? 0),
                        style: robotoBold.copyWith(
                            fontSize: 18, color: theme.primaryColor)),
                    if (goods != null)
                      Text(
                          arabic
                              ? '${money(goods)} منتجات + ${money(order.shippingCost ?? 0)} شحن'
                              : '${money(goods)} goods + ${money(order.shippingCost ?? 0)} shipping',
                          style: muted.copyWith(fontSize: 11)),
                  ]),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in lines.take(2))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            _thumbnail(context, line.productDetails),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(line.productDetails?.name ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: robotoMedium),
                            ),
                            const SizedBox(width: 8),
                            Text(
                                arabic
                                    ? 'الكمية: ${line.qty}'
                                    : 'Qty: ${line.qty}',
                                style: muted),
                          ]),
                        ),
                      if (lines.length > 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                              arabic
                                  ? 'و${lines.length - 2} منتجات أخرى'
                                  : '+${lines.length - 2} more',
                              style: muted),
                        ),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(50),
                              color: statusColor.withValues(alpha: .12)),
                          child: Text(status,
                              style: robotoBold.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: statusColor)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(city ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: muted),
                        ),
                        if (order.editedStatus == 1 &&
                            (due || (order.editReturnAmount ?? 0) > 0))
                          JustTheTooltip(
                            backgroundColor: Colors.black87,
                            controller: tooltipController,
                            preferredDirection: AxisDirection.up,
                            content: Padding(
                                padding: const EdgeInsets.all(
                                    Dimensions.paddingSizeSmall),
                                child: Text(
                                    getTranslated(
                                            due
                                                ? 'customer_will_pay_due'
                                                : 'contact_the_admin_to_return',
                                            context) ??
                                        '',
                                    style: robotoRegular.copyWith(
                                        color: Colors.white))),
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.info_outline, size: 18),
                              onPressed: () => tooltipController.showTooltip(),
                            ),
                          ),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 14, color: theme.hintColor),
                      ]),
                    ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbnail(BuildContext context, ProductDetails? product) {
    final theme = Theme.of(context);
    var image = product?.thumbnailFullUrl?.path ?? '';
    final file = product?.thumbnail ?? '';
    if (image.isEmpty && file.isNotEmpty && file != 'def.png') {
      final base = context
          .read<SplashController?>()
          ?.configModel
          ?.baseUrls
          ?.productThumbnailUrl;
      if (base != null) image = '$base/$file';
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 44,
        height: 44,
        color: theme.hintColor.withValues(alpha: .1),
        child: image.isEmpty
            ? Icon(Icons.image_outlined, size: 20, color: theme.hintColor)
            : CustomImageWidget(image: image, width: 44, height: 44),
      ),
    );
  }

  /// The portion decides what the vendor sees, as on the website.
  (String, Color) _status(BuildContext context, Order order, bool arabic) {
    final portions =
        order.fulfillmentEligibility?['portions'] as List? ?? const [];
    final statuses = portions.map((p) => '${(p as Map)['status']}').toList();
    final portion = statuses
            .where((s) =>
                !const ['rejected', 'canceled', 'reassigned'].contains(s))
            .firstOrNull ??
        statuses.firstOrNull;
    const labels = {
      'available': 'بانتظار قرارك',
      'accepted': 'جارٍ التجهيز',
      'preparing': 'جارٍ التجهيز',
      'ready': 'جاهز للتسليم',
      'shipping': 'في الطريق',
      'delivered': 'تم التسليم',
      'rejected': 'مرفوض',
      'canceled': 'ملغي',
      'reassigned': 'أُعيد تعيينه',
    };
    final key = portion ?? order.orderStatus ?? '';
    final color = switch (key) {
      'delivered' => AppDesign.success,
      'rejected' || 'canceled' || 'returned' || 'failed' => AppDesign.danger,
      'available' || 'pending' => const Color(0xFFEF6C00),
      _ => Theme.of(context).colorScheme.primary,
    };
    final text = arabic && labels[portion] != null
        ? labels[portion]!
        : getTranslated(order.orderStatus, context) ??
            (order.orderStatus ?? '');
    return (text, color);
  }

  Widget _lockedOrderCard(BuildContext context) => Card(
        child: ListTile(
          leading: const Icon(Icons.hourglass_empty),
          title: Text(getTranslated('pending_admin_review', context) ?? ''),
          subtitle: Text(getTranslated(
                  'vendor_order_waiting_for_administrative_release', context) ??
              ''),
        ),
      );
}
