import 'package:sixvalley_vendor_app/data/model/response/base/error_response.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/auth_screen.dart';

class ApiChecker {
  static void checkApi(ApiResponse apiResponse, {bool firebaseResponse = false}) {
    final context = Get.context;
    if (context == null || !context.mounted) return;
    final error = apiResponse.error;
    if (error == 'unauthorized') {
      final auth = context.read<AuthController>();
      if (auth.isUnAuthorize) return;
      auth.setUnAuthorize(true, update: true);
      auth.clearSharedData();
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
      return;
    }
    final message = _message(error);
    if (message == null || message.isEmpty) return;
    showCustomSnackBarWidget(
        firebaseResponse ? message.replaceAll('_', ' ') : message,
        context,
        sanckBarType: SnackBarType.error);
  }

  static String failureMessage(dynamic error) {
    final message = _message(error);
    return message == null || message.trim().isEmpty
        ? 'Unexpected server response'
        : message;
  }

  static String? _message(dynamic error) {
    if (error is String || error == null) return error;
    final parsed = error is ErrorResponse ? error : ErrorResponse.fromJson(error);
    final errors = parsed.errors;
    return errors == null || errors.isEmpty
        ? 'Unexpected server response'
        : errors.first.message;
  }
}
