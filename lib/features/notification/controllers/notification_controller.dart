import 'package:flutter/cupertino.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/notification/domain/models/auction_notification_model.dart';
import 'package:sixvalley_vendor_app/features/notification/domain/models/notification_model.dart';
import 'package:sixvalley_vendor_app/features/notification/domain/services/notification_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/api_checker.dart';

class NotificationController with ChangeNotifier{

  final NotificationServiceInterface notificationServiceInterface ;
  NotificationController({required this.notificationServiceInterface});


  NotificationItemModel? notificationModel;

  AuctionNotificationListModel? _auctionNotificationModel;
  AuctionNotificationListModel? get auctionNotificationModel => _auctionNotificationModel;

  bool _isAuctionNotificationLoading = false;
  bool get isAuctionNotificationLoading => _isAuctionNotificationLoading;
  int _notificationSerial = 0;
  int _auctionSerial = 0;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _notificationSerial++;
    _auctionSerial++;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> getNotificationList(int offset) async {
    final serial = ++_notificationSerial;
    try {
      final ApiResponse apiResponse =
          await notificationServiceInterface.getNotificationList(offset);
      if (_disposed || serial != _notificationSerial) return;
      if (apiResponse.response?.statusCode == 200 &&
          apiResponse.response?.data is Map) {
        final parsed = NotificationItemModel.fromJson(
            Map<String, dynamic>.from(apiResponse.response!.data));
        if (offset == 1) {
          notificationModel = parsed;
        } else {
          notificationModel?.notification?.addAll(parsed.notification ?? const []);
          notificationModel?.offset = parsed.offset;
          notificationModel?.totalSize = parsed.totalSize;
        }
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    } catch (_) {
      if (!_disposed && serial == _notificationSerial) {
        ApiChecker.checkApi(ApiResponse.withError('Notification load failed'));
      }
    } finally {
      if (!_disposed && serial == _notificationSerial) _safeNotify();
    }
  }

  Future<void> getAuctionNotificationList(int offset, {int limit = 10}) async {
    final serial = ++_auctionSerial;
    if (offset == 1) {
      _auctionNotificationModel = null;
      _isAuctionNotificationLoading = true;
      _safeNotify();
    }
    try {
      final ApiResponse apiResponse = await notificationServiceInterface
          .getAuctionNotificationList(limit: limit, offset: offset);
      if (_disposed || serial != _auctionSerial) return;
      if (apiResponse.response?.statusCode == 200 &&
          apiResponse.response?.data is Map) {
        final parsed = AuctionNotificationListModel.fromJson(
            Map<String, dynamic>.from(apiResponse.response!.data));
        if (offset == 1) {
          _auctionNotificationModel = parsed;
        } else {
          _auctionNotificationModel?.notifications
              ?.addAll(parsed.notifications ?? const []);
          _auctionNotificationModel?.offset = parsed.offset;
          _auctionNotificationModel?.totalSize = parsed.totalSize;
        }
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    } catch (_) {
      if (!_disposed && serial == _auctionSerial) {
        ApiChecker.checkApi(
            ApiResponse.withError('Auction notification load failed'));
      }
    } finally {
      if (!_disposed && serial == _auctionSerial) {
        _isAuctionNotificationLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> markAuctionNotificationSeen({int? id}) async {
    final ApiResponse apiResponse =
        await notificationServiceInterface.markAuctionNotificationSeen(id: id);
    if (_disposed) return;
    if (apiResponse.response?.statusCode == 200) {
      final data = apiResponse.response!.data;
      if (id != null) {
        final list = _auctionNotificationModel?.notifications;
        if (list != null) {
          for (final item in list) {
            if (item.id == id) {
              item.isRead = true;
              break;
            }
          }
        }
      }
      if (data is Map) {
        final unreadCount = int.tryParse('${data['unread_count']}');
        if (unreadCount != null && _auctionNotificationModel != null) {
          _auctionNotificationModel!.newNotification = unreadCount;
        }
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _safeNotify();
  }

  Future<void> seenNotification(int id) async {
    final ResponseModel responseModel =
        await notificationServiceInterface.seenNotification(id);
    if (_disposed) return;
    if (responseModel.isSuccess) {
      await getNotificationList(1);
    }
    _safeNotify();
  }
}