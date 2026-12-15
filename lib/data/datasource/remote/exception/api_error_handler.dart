import 'package:dio/dio.dart';

class ApiErrorHandler {
  static dynamic getMessage(dynamic error) {
    if (error is! DioException) return 'Unexpected error occurred';
    return switch (error.type) {
      DioExceptionType.cancel => 'Request to API server was cancelled',
      DioExceptionType.connectionTimeout => 'Connection timeout with API server',
      DioExceptionType.sendTimeout => 'Send timeout',
      DioExceptionType.receiveTimeout => 'Receive timeout',
      DioExceptionType.badCertificate => 'Server certificate verification failed',
      DioExceptionType.connectionError => 'Connection to API server failed',
      DioExceptionType.unknown => 'Unexpected network error',
      DioExceptionType.badResponse => _responseMessage(error),
    };
  }

  static String _responseMessage(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    if (status == 500) return 'Internal server error';
    if (status == 503) return _text(data, 'message') ?? 'Service unavailable';
    if (status != null && status >= 500) return 'Server error ($status)';
    if (status == 403 && _text(data, 'key') != null) {
      return _text(data, 'key')!;
    }
    if (status == 401 && _text(data, 'loginStatus') != null) {
      return _text(data, 'loginStatus')!;
    }
    if (status == 422 && _text(data, 'message') != null) {
      return _text(data, 'message')!;
    }
    final errors = data is Map ? data['errors'] : null;
    if (errors is List) {
      for (final item in errors) {
        final message = _text(item, 'message');
        if (message != null) return message;
      }
    } else if (errors is Map) {
      for (final messages in errors.values) {
        if (messages is! List) continue;
        for (final message in messages) {
          if (message is String && message.trim().isNotEmpty) return message;
        }
      }
    }
    return _text(data, 'message') ?? _statusMessage(status);
  }

  static String? _text(dynamic data, String key) {
    final value = data is Map ? data[key] : null;
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  static String _statusMessage(int? status) => switch (status) {
    401 => 'unauthorized',
    422 => 'Failed to validate request',
    429 => 'Too many requests',
    null => 'Missing server response',
    _ => 'Failed to load data - status code: $status',
  };
}
