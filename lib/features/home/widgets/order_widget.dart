import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:flutter/material.dart';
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
    final muted = TextStyle(color: Theme.of(context).hintColor, fontSize: 13);
    final due = (order.editDueAmount ?? 0) > 0;
    final created = DateTime.tryParse('${order.createdAt}')?.toLocal();
    final payment = (order.paymentMethod ?? '').isEmpty
        ? null
        : getTranslated(order.paymentMethod!, context);
    final statusColor = _getStatusTextColor(context, order.orderStatus);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesign.radiusMedium),
            side: BorderSide(color: Theme.of(context).dividerColor)),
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
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                        '${order.maskedOrderReference ?? '#${order.id}'}${order.orderType == 'POS' ? ' (POS)' : ''}${order.editedStatus == 1 ? ' · ${getTranslated('edited', context)}' : ''}',
                        style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeLarge)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(50),
                        color: _getStatusBgColor(context, order.orderStatus)),
                    child: Text(
                        getTranslated(order.orderStatus, context) ??
                            (order.orderStatus ?? ''),
                        style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: statusColor)),
                  ),
                ]),
                if (order.queuePosition != null)
                  Text(
                      "${getTranslated('seller_queue', context) ?? 'Queue'} #${order.queuePosition}${order.isCurrentQueueOrder == true ? ' - ${getTranslated('current_order', context) ?? 'Current'}' : ''}",
                      style: muted),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: Text(
                        [
                          if (created != null)
                            DateFormat.MMMd(Localizations.localeOf(context)
                                    .languageCode)
                                .add_jm()
                                .format(created),
                          if (payment != null) payment,
                        ].join(' · '),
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
                  Text(
                      PriceConverter.convertPrice(
                          context, order.orderAmount ?? 0),
                      style: robotoBold.copyWith(
                          fontSize: Dimensions.fontSizeLarge,
                          color: Theme.of(context).primaryColor)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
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
  Color _getStatusBgColor(BuildContext context, String? status) {
    switch (status) {
      case 'delivered':
      case 'confirmed':
        return Theme.of(context)
            .colorScheme
            .onTertiaryContainer
            .withValues(alpha: .1);
      case 'pending':
      case 'processing':
        return Theme.of(context).colorScheme.primary.withValues(alpha: .1);
      case 'canceled':
      case 'failed':
        return Theme.of(context).colorScheme.error.withValues(alpha: .1);
      default:
        return Theme.of(context).colorScheme.secondary.withValues(alpha: .1);
    }
  }

  Color _getStatusTextColor(BuildContext context, String? status) {
    switch (status) {
      case 'delivered':
      case 'confirmed':
        return Theme.of(context).colorScheme.onTertiaryContainer;
      case 'pending':
      case 'processing':
        return Theme.of(context).colorScheme.primary;
      case 'canceled':
      case 'failed':
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.secondary;
    }
  }
}
