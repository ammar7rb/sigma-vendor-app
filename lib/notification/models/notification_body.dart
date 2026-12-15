

class NotificationBody {
  int? orderId;
  int? orderDetailsId;
  int? refundId;
  int? auctionId;
  String? type;
  String? messageKey;


  NotificationBody({
    this.orderId,
    this.orderDetailsId,
    this.refundId,
    this.auctionId,
    this.type,
    this.messageKey,
  });

  NotificationBody.fromJson(Map<String, dynamic> json) {
    if(json['order_id'] != null && json['order_id'] != ''){
      orderId = int.tryParse(json['order_id'].toString());
    }
    if(json['order_details_id'] != null && json['order_details_id'] != ''){
      orderDetailsId = int.tryParse(json['order_details_id'].toString());
    }
    type = json['type'] is String ? json['type'] : null;
    if ((orderId ?? 0) <= 0) {
      orderId = null;
      if (type?.toLowerCase() == 'order') type = 'notification';
    }
    messageKey = json['message_key'] is String ? json['message_key'] : null;
    if(json['refund_id'] != null && json['refund_id'] != ''){
      refundId = int.tryParse(json['refund_id'].toString());
    }
    if(json['auction_id'] != null && json['auction_id'] != ''){
      auctionId = int.tryParse(json['auction_id'].toString());
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['order_id'] = orderId;
    data['order_details_id'] = orderDetailsId;
    data['refund_id'] = refundId;
    data['auction_id'] = auctionId;
    data['type'] = type;
    data['message_key'] = messageKey;
    return data;
  }


}