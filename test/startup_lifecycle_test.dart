import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';

class _Config implements SplashServiceInterface {
  final calls = <Completer<ApiResponse>>[];

  @override
  Future<ApiResponse> getConfig() {
    final request = Completer<ApiResponse>();
    calls.add(request);
    return request.future;
  }

  @override
  String getCurrency() => '';

  void respond(int index, int id, {bool timer = false}) {
    calls[index].complete(ApiResponse.withSuccess(Response<dynamic>(
      requestOptions: RequestOptions(path: '/config'),
      statusCode: 200,
      data: {
        'system_default_currency': id,
        'currency_list': [
          {'id': id, 'code': 'EGP', 'exchange_rate': 1}
        ],
        'unit': ['pc'],
        'colors': [],
        if (timer)
          'maintenance_mode': {
            'maintenance_status': 0,
            'selected_maintenance_system': {'vendor_app': 1},
            'maintenance_type_and_duration': {
              'maintenance_duration': 'customize',
              'start_date': DateTime.now()
                  .add(const Duration(minutes: 20))
                  .toIso8601String(),
            },
          },
      },
    )));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Config service;
  late SplashController splash;
  setUp(() {
    service = _Config();
    splash = SplashController(serviceInterface: service);
  });

  test('a stale configuration cannot overwrite the newest default currency',
      () async {
    final old = splash.initConfig();
    final current = splash.initConfig();
    service.respond(1, 7);
    expect(await current, isTrue);
    service.respond(0, 2);
    expect(await old, isFalse);
    expect(splash.configModel!.systemDefaultCurrency, 7);
    splash.dispose();
  });

  test('configuration received after disposal is ignored', () async {
    final pending = splash.initConfig();
    splash.dispose();
    service.respond(0, 3);
    expect(await pending, isFalse);
    expect(splash.configModel, isNull);
  });

  testWidgets('disposing cancels scheduled maintenance checks', (tester) async {
    final pending = splash.initConfig();
    service.respond(0, 4, timer: true);
    expect(await pending, isTrue);
    splash.dispose();
  });
}
