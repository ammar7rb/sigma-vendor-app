import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

class NewOrderAlert extends StatefulWidget {
  const NewOrderAlert({
    super.key,
    required this.orderIds,
    required this.onOpen,
  });

  final Set<String> orderIds;
  final VoidCallback onOpen;

  @override
  State<NewOrderAlert> createState() => _NewOrderAlertState();
}

class _NewOrderAlertState extends State<NewOrderAlert> {
  final Set<String> _acknowledged = {};
  Set<String> _visible = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateAlert();
  }

  @override
  void didUpdateWidget(covariant NewOrderAlert oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasNewOrders =
        widget.orderIds.difference(oldWidget.orderIds).isNotEmpty;
    _visible = _visible.intersection(widget.orderIds);
    if (hasNewOrders || widget.orderIds.difference(_acknowledged).isEmpty) {
      _updateAlert();
    }
  }

  void _updateAlert() {
    _timer?.cancel();
    _visible = widget.orderIds.difference(_acknowledged);
    if (_visible.isEmpty) return;

    unawaited(SystemSound.play(SystemSoundType.alert));
    _timer = Timer(const Duration(seconds: 15), () {
      setState(() => _visible = {});
      _timer = Timer(const Duration(minutes: 9, seconds: 45), () {
        setState(_updateAlert);
      });
    });
  }

  void _dismiss() {
    _timer?.cancel();
    setState(() {
      _acknowledged.addAll(_visible);
      _visible = {};
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_visible.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    String tr(String key) => getTranslated(key, context) ?? '';

    return Align(
      alignment: AlignmentDirectional.bottomStart,
      child: Padding(
        padding: AppDesign.pagePadding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Material(
            elevation: 6,
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppDesign.radiusMedium),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.notifications_none,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _visible.length == 1
                              ? tr('vendor_new_order_alert')
                              : tr('vendor_new_orders_alert')
                                  .replaceAll('{count}', '${_visible.length}'),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ),
                    _buildCloseIconButton(context),
                  ]),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () {
                          _dismiss();
                          widget.onOpen();
                        },
                        child: Text(tr('vendor_order_alert_open')),
                      ),
                      TextButton(
                        onPressed: _dismiss,
                        child: Text(tr('vendor_order_alert_later')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconButton _buildCloseIconButton(BuildContext context) {
    return IconButton(
      tooltip:
          MaterialLocalizations.of(context).closeButtonTooltip,
      onPressed: _dismiss,
      icon: const Icon(Icons.close),
    );
  }
}
