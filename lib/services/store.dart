import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/conversation.dart';

class Store {
  static const _kChats = 'claudio.conversations.v1';
  static const _kSettings = 'claudio.settings.v1';

  final SharedPreferences _prefs;

  Store(this._prefs);

  static Future<Store> open() async => Store(await SharedPreferences.getInstance());

  AppSettings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return AppSettings.defaults();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AppSettings.defaults();
    }
  }

  List<Conversation> loadConversations() {
    final raw = _prefs.getString(_kChats);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSettings(AppSettings settings) =>
      _prefs.setString(_kSettings, jsonEncode(settings.toJson()));

  Future<void> saveConversations(List<Conversation> conversations) {
    var payload = conversations.map((c) => c.toJson()).toList();
    // localStorage do navegador tem pouco espaço: imagens ficam só na sessão.
    if (kIsWeb) {
      for (final chat in payload) {
        for (final msg in (chat['messages'] as List)) {
          for (final att in (msg['attachments'] as List)) {
            (att as Map).remove('base64');
          }
        }
      }
    }
    return _prefs.setString(_kChats, jsonEncode(payload));
  }

  Future<void> wipeConversations() => _prefs.remove(_kChats);
}
