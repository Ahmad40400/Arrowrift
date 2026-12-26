import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On/off settings ko SaveStorage ki tarah do jagah save karta hai
/// (SharedPreferences + app ki file), taake restart par reset na hon.
class SettingsStore {
  SettingsStore._();

  static const Duration _timeout = Duration(seconds: 3);

  static Future<bool> read(String key, {bool fallback = true}) async {
    // 1) file (Android par sab se bharosemand)
    final map = await _readMap();
    final value = map[key];
    if (value is bool) return value;
    // 2) purani prefs wali value
    try {
      final prefs = await SharedPreferences.getInstance().timeout(_timeout);
      return prefs.getBool(key) ?? fallback;
    } catch (e) {
      debugPrint('SettingsStore read: $e');
      return fallback;
    }
  }

  // Writes ek ke baad ek, taake do toggles ek doosre ko overwrite na karein
  static Future<void> _queue = Future<void>.value();

  static Future<void> write(String key, bool value) {
    return _queue = _queue.then((_) => _write(key, value));
  }

  static Future<void> _write(String key, bool value) async {
    try {
      final file = await _file();
      if (file != null) {
        final map = await _readMap();
        map[key] = value;
        await file.writeAsString(jsonEncode(map), flush: true);
      }
    } catch (e) {
      debugPrint('SettingsStore file write: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance().timeout(_timeout);
      await prefs.setBool(key, value).timeout(_timeout);
    } catch (e) {
      debugPrint('SettingsStore prefs write: $e');
    }
  }

  static Future<Map<String, dynamic>> _readMap() async {
    try {
      final file = await _file();
      if (file != null && await file.exists()) {
        return Map<String, dynamic>.from(
          jsonDecode(await file.readAsString()) as Map,
        );
      }
    } catch (e) {
      debugPrint('SettingsStore file read: $e');
    }
    return <String, dynamic>{};
  }

  // SaveStorage wala hi tareeqa (extra package nahi chahiye)
  static Future<File?> _file() async {
    if (kIsWeb) return null;
    try {
      if (!Platform.isAndroid) return null;
      final bytes = await File('/proc/self/cmdline').readAsBytes();
      final name = utf8
          .decode(bytes.takeWhile((b) => b != 0).toList(), allowMalformed: true)
          .trim()
          .split(':')
          .first;
      if (name.isEmpty) return null;
      for (final root in ['/data/user/0/$name', '/data/data/$name']) {
        try {
          final dir = Directory('$root/files');
          if (!await dir.exists()) await dir.create(recursive: true);
          return File('${dir.path}/arrowrift_settings.json');
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('SettingsStore path: $e');
    }
    return null;
  }
}
