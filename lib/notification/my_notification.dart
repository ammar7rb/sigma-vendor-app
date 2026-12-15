import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/login_screen.dart';
import 'package:sixvalley_vendor_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixvalley_vendor_app/features/maintenance/maintenance_screen.dart';
import 'package:sixvalley_vendor_app/features/product/screens/product_list_screen.dart';
import 'package:sixvalley_vendor_app/features/refund/domain/models/refund_model.dart';
import 'package:sixvalley_vendor_app/features/refund/screens/refund_details_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/wallet_screen.dart';
import 'package:sixvalley_vendor_app/notification/models/notification_body.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:sixvalley_vendor_app/features/notification/screens/notification_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_product_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_details_screen.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/order_details_screen.dart';

import '../main.dart';

class MyNotification {

  static Future<void> initialize(FlutterLocalNotificationsPlugin plugin) async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('notification_icon'),
      iOS: DarwinInitializationSettings(),
    );
    await plugin.initialize(settings: settings, onDidReceiveNotificationResponse: _tap);
    FirebaseMessaging.onMessage.listen((message) => _receive(message, plugin));
    FirebaseMessaging.onMessageOpenedApp.listen(_opened);
  }

  static void _tap(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) throw const FormatException();
      _open(NotificationBody.fromJson(data));
    } on FormatException {
      debugPrint('Invalid local notification encoding');
    }
  }

  static Future<void> _opened(RemoteMessage message) async {
    if (message.data['type'] == 'maintenance_mode') return _maintenance();
    _open(NotificationBody.fromJson(message.data),
        title: message.notification?.title, legacyId: message.notification?.titleLocKey);
  }

  static void _open(NotificationBody payload, {String? title, String? legacyId}) {
    final navigator = Get.navigator;
    final context = Get.context;
    if (navigator == null || !navigator.mounted || context == null || !context.mounted) return;
    final auctions = context.read<SplashController>().configModel?.isAuctionFeatureEnabled == true;
    final screen = destination(payload, title: title, legacyId: legacyId, auctions: auctions);
    navigator.push(MaterialPageRoute(builder: (_) => screen));
  }

  @visibleForTesting
  static Widget destination(NotificationBody payload,
      {String? title, String? legacyId, required bool auctions}) {
    final type = payload.type;
    if (type == 'chatting' || type == 'Theme' ||
        title?.contains('chatting') == true || title?.contains('Theme') == true) {
      return const NotificationScreen();
    }
    if (type == 'refund') {
      if (payload.refundId == null || payload.orderDetailsId == null) {
        return const NotificationScreen();
      }
      return RefundDetailsScreen(fromNotification: true,
          refundModel: RefundModel(id: payload.refundId), orderDetailsId: payload.orderDetailsId);
    }
    if (type == 'wallet_withdraw') return const WalletScreen(fromNotification: true);
    if (type == 'product_request_approved_message') {
      return const ProductListMenuScreen(fromNotification: true);
    }
    if (type?.startsWith('auction') == true) {
      if (!auctions || (payload.auctionId ?? 0) <= 0) return const NotificationScreen();
      return AuctionDetailsScreen(fromNotification: false, auctionId: payload.auctionId!);
    }
    final order = payload.orderId ?? int.tryParse(legacyId ?? '');
    if (order != null && order > 0) {
      return OrderDetailsScreen(orderId: order, fromNotification: true);
    }
    return const NotificationScreen();
  }

  static Future<void> _maintenance() async {
    final context = Get.context;
    if (context == null || !context.mounted) return;
    final splash = context.read<SplashController>();
    await splash.initConfig();
    if (!context.mounted) return;
    final maintenance = splash.configModel?.maintenanceModeData;
    if (maintenance?.maintenanceStatus == 1 &&
        maintenance?.selectedMaintenanceSystem?.vendorApp == 1) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => const MaintenanceScreen(),
        settings: const RouteSettings(name: 'MaintenanceScreen'),
      ));
    } else if (maintenance?.maintenanceStatus == 0 && splash.isMaintenanceModeScreen()) {
      final loggedIn = context.read<AuthController>().isLoggedIn();
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => loggedIn ? const DashboardScreen() : const LoginScreen()));
    }
  }

  static Future<void> _receive(RemoteMessage message, FlutterLocalNotificationsPlugin plugin) async {
    final type = message.data['type'];
    if (type == 'maintenance_mode') return _maintenance();
    final context = Get.context;
    if (message.notification?.title?.contains('Theme') == true) {
      _open(NotificationBody(type: 'Theme'));
    }
    if (type == 'auction_new_bid' && context != null && context.mounted &&
        context.read<SplashController>().configModel?.isAuctionFeatureEnabled == true) {
      final id = NotificationBody.fromJson(message.data).auctionId;
      if (id != null && id > 0 && AuctionDetailsScreen.activeAuctionId == id) {
        await context.read<AuctionProductController>().getBidList(id, 1);
        return;
      }
    }
    await showNotification(message, plugin, false);
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln, bool data) async {
    final rawTitle = message.data['title'];
    final title = rawTitle is String ? rawTitle : message.notification?.title;
    final body = message.data['body'] ?? message.notification?.body ?? message.data['description'];
    if (body is! String || body.isEmpty) return;
    final image = message.data['image'];
    final payload = NotificationBody.fromJson(message.data).toJson();
    if (image is String && image.isNotEmpty) {
      final url = image.startsWith('http') ? image :
          '${AppConstants.baseUrl}/storage/app/public/notification/$image';
      try {
        await showBigPictureNotificationHiddenLargeIcon(title, body, payload, url, fln);
        return;
      } catch (error) {
        debugPrint('Notification image unavailable (${error.runtimeType})');
      }
    }
    await showBigTextNotification(title, body, payload, fln);
  }

  static Future<void> showBigTextNotification(String? title, String body, Map<String, dynamic> data, FlutterLocalNotificationsPlugin fln) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body, htmlFormatBigText: true,
      contentTitle: title, htmlFormatContentTitle: true,
    );
    AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'your channel id', 'your channel name', importance: Importance.max,
      styleInformation: bigTextStyleInformation, priority: Priority.max, playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show( id: 0, title: title, body: body, notificationDetails: platformChannelSpecifics, payload: jsonEncode(data));
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String? title, String? body, Map<String, dynamic> data, String image, FlutterLocalNotificationsPlugin fln) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath = await _downloadAndSaveFile(image, 'bigPicture');
    final BigPictureStyleInformation bigPictureStyleInformation = BigPictureStyleInformation(
      FilePathAndroidBitmap(bigPicturePath), hideExpandedLargeIcon: true,
      contentTitle: title, htmlFormatContentTitle: true,
      summaryText: body, htmlFormatSummaryText: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'your channel id', 'your channel name',
      largeIcon: FilePathAndroidBitmap(largeIconPath), priority: Priority.max, playSound: true,
      styleInformation: bigPictureStyleInformation, importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: 0, title: title, body: body, notificationDetails: platformChannelSpecifics, payload: jsonEncode(data));
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final Response response = await Dio().get(url, options: Options(responseType: ResponseType.bytes));
    final File file = File(filePath);
    await file.writeAsBytes(response.data);
    return filePath;
  }

}

@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  if (kDebugMode) debugPrint('Vendor background notification received');
}
