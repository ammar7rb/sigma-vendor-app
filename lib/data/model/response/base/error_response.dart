//errors : [{"code":"l_name","message":"The last name field is required."},{"code":"password","message":"The password field is required."}]

class ErrorResponse {
  List<Errors>? _errors;

  List<Errors>? get errors => _errors;

  ErrorResponse({
      List<Errors>? errors}){
    _errors = errors;
}

  ErrorResponse.fromJson(dynamic json) {
    final items = <Errors>[];
    void add(Object? code, Object? message) {
      if (message is String && message.trim().isNotEmpty) {
        items.add(Errors(code: code?.toString(), message: message));
      }
    }

    final errorsData = json is Map ? json['errors'] : null;
    if (errorsData is List) {
      for (final item in errorsData) {
        if (item is Map) {
          add(item['code'], item['message']);
        } else {
          add(null, item);
        }
      }
    } else if (errorsData is Map) {
      errorsData.forEach((key, value) {
        if (value is List) {
          for (final message in value) {
            add(key, message);
          }
        } else {
          add(key, value);
        }
      });
    }
    if (items.isEmpty && json is Map) add(null, json['message']);
    _errors = items;
  }

  Map<String, dynamic> toJson() {
    var map = <String, dynamic>{};
    if (_errors != null) {
      map["errors"] = _errors!.map((v) => v.toJson()).toList();
    }
    return map;
  }

}

/// code : "l_name"
/// message : "The last name field is required."

class Errors {
  String? _code;
  String? _message;

  String? get code => _code;
  String? get message => _message;

  Errors({
      String? code, 
      String? message}){
    _code = code;
    _message = message;
}

  Errors.fromJson(dynamic json) {
    _code = json["code"];
    _message = json["message"];
  }

  Map<String, dynamic> toJson() {
    var map = <String, dynamic>{};
    map["code"] = _code;
    map["message"] = _message;
    return map;
  }

}