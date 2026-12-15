import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';
import 'package:sixvalley_vendor_app/features/notification/screens/notification_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_details_screen.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sixvalley_vendor_app/notification/my_notification.dart';
import 'package:sixvalley_vendor_app/notification/models/notification_body.dart';

void main() {
  test('background handler accepts data without a notification', () async {
    await myBackgroundMessageHandler(const RemoteMessage(data: {'type': 'order'}));
  });

  test('silent push does not try to render a missing body', () async {
    await MyNotification.showNotification(const RemoteMessage(data: {'image': 42}),
        FlutterLocalNotificationsPlugin(), false);
  });

  test('malformed metadata cannot crash notification parsing', () {
    final body = NotificationBody.fromJson({
      'order_id': '42',
      'message_key': [],
      'type': {},
    });
    expect(body.orderId, 42);
    expect(body.type, isNull);
    expect(body.messageKey, isNull);
  });

  test('handlers keep private payloads out of diagnostics', () {
    final source = File('lib/notification/my_notification.dart').readAsStringSync();
    for (final value in ['message.toMap()', 'print(e)', 'print("onBackground:',
      'debugPrint("onBackground:', 'log("==Payload', 'message.notification!.title!']) {
      expect(source.contains(value), isFalse, reason: value);
    }
  });

  test('cold start never dereferences a missing order identifier', () {
    for (final value in [null, -1, 'bad', 0]) {
      final body = NotificationBody.fromJson({'type': 'order', 'order_id': value});
      expect(body.type, 'notification');
      expect(body.orderId, isNull);
    }
  });

  test('one order target prefers the payload to the title key', () {
    final screen = MyNotification.destination(NotificationBody(type: 'order', orderId: 42),
        title: 'طلب', legacyId: '53', auctions: false);
    expect((screen as OrderDetailsScreen).orderId, 42);
  });

  test('auction notifications honor the current configuration', () {
    final event = NotificationBody(type: 'auction_new_bid', auctionId: 1);
    expect(MyNotification.destination(event, auctions: false), isA<NotificationScreen>());
    expect(MyNotification.destination(event, auctions: true), isA<AuctionDetailsScreen>());
  });
}
