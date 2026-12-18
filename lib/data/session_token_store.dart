import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

/// Synchronous session reads for Dio and repositories after startup migration.
class SessionTokenStore {
  SessionTokenStore._(this._preferences);

  static final _stores = Expando<SessionTokenStore>();
  static const _storage = FlutterSecureStorage();
  static const _legacy = AppConstants.token;
  static const _key = 'sigma.vendor.bearer.v1';
  static const _enabled = 'sigma.vendor.session.enabled';

  final SharedPreferences _preferences;
  Future<void> _pending = Future<void>.value();
  String? _token;
  bool _initialized = false;

  static SessionTokenStore of(SharedPreferences preferences) =>
      _stores[preferences] ??= SessionTokenStore._(preferences);

  String? get current =>
      _initialized ? _token : _valid(_preferences.getString(_legacy));

  static String? _valid(String? raw) {
    final value = raw?.trim();
    return value == null || value.isEmpty || value == 'null' ? null : value;
  }

  Future<void> _serialize(Future<void> Function() action) async {
    final previous = _pending;
    final done = Completer<void>();
    _pending = done.future;
    try {
      await previous;
      await action();
    } finally {
      done.complete();
    }
  }

  Future<void> restore() => _serialize(() async {
        _initialized = true;
        _token = null;
        final enabled = _preferences.getBool(_enabled);
        final legacy = _valid(_preferences.getString(_legacy));
        try {
          if (enabled == true) {
            _token = _valid(await _storage.read(key: _key));
          } else if (enabled == null && legacy != null) {
            await _persist(legacy);
          }
        } on PlatformException catch (error) {
          _reportUnavailable(error);
        } on MissingPluginException catch (error) {
          _reportUnavailable(error);
        } finally {
          await _removeLegacy();
        }
      });

  void _reportUnavailable(Object error) {
    _token = null;
    debugPrint('Session restore unavailable (${error.runtimeType})');
  }

  Future<void> _removeLegacy() async {
    if (_preferences.containsKey(_legacy) &&
        !await _preferences.remove(_legacy)) {
      throw StateError('Unable to clear legacy session');
    }
  }

  Future<void> _persist(String value) async {
    await _storage.write(key: _key, value: value);
    if (!await _preferences.setBool(_enabled, true)) {
      await _storage.delete(key: _key);
      throw StateError('Unable to activate session');
    }
    _token = value;
  }

  Future<void> save(String raw, {void Function(String)? publish}) =>
      _serialize(() async {
        final value = _valid(raw);
        if (value == null) throw const FormatException('Invalid session');
        await _persist(value);
        _initialized = true;
        await _removeLegacy();
        publish?.call(value);
      });

  Future<void> clear({VoidCallback? revoke}) => _serialize(() async {
        _initialized = true;
        _token = null;
        revoke?.call();
        final stored = _preferences.getBool(_enabled) == true;
        // A failed keychain delete must not resurrect this login on restart.
        if (!await _preferences.setBool(_enabled, false)) {
          throw StateError('Unable to disable session');
        }
        await _removeLegacy();
        if (!stored) return;
        try {
          await _storage.delete(key: _key);
        } on PlatformException catch (error) {
          _reportUnavailable(error);
        } on MissingPluginException catch (error) {
          _reportUnavailable(error);
        }
      });
}
