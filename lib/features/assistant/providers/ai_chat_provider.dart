import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists AI Assistant conversation history locally and exposes it for cloud sync.
class AiChatNotifier extends Notifier<List<Map<String, String>>> {
  static const String _chatPrefsKey = 'meeqaf_ai_chat_history_v1';
  static const int maxStoredMessages = 100;

  @override
  List<Map<String, String>> build() {
    _loadMessages();
    return const [];
  }

  Future<void> _loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chatPrefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final parsed = <Map<String, String>>[];
      for (final item in decoded) {
        if (item is Map) {
          final role = (item['role'] ?? '').toString();
          final msg = (item['message'] ?? '').toString();
          if ((role == 'user' || role == 'model') && msg.isNotEmpty) {
            parsed.add({'role': role, 'message': msg});
          }
        }
      }
      state = parsed.length > maxStoredMessages
          ? parsed.sublist(parsed.length - maxStoredMessages)
          : parsed;
    } catch (_) {}
  }

  Future<void> _saveMessages(List<Map<String, String>> list) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = list.length > maxStoredMessages
        ? list.sublist(list.length - maxStoredMessages)
        : list;
    await prefs.setString(_chatPrefsKey, jsonEncode(trimmed));
  }

  Future<void> addMessage(String role, String message) async {
    final clean = message.trim();
    if (clean.isEmpty) return;
    final next = [
      ...state,
      {'role': role, 'message': clean},
    ];
    final trimmed = next.length > maxStoredMessages
        ? next.sublist(next.length - maxStoredMessages)
        : next;
    state = trimmed;
    await _saveMessages(trimmed);
  }

  Future<void> clearHistory() async {
    state = const [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chatPrefsKey);
  }

  Future<void> replaceFromSync(List<Map<String, String>> messages) async {
    final trimmed = messages.length > maxStoredMessages
        ? messages.sublist(messages.length - maxStoredMessages)
        : List<Map<String, String>>.from(messages);
    state = trimmed;
    await _saveMessages(trimmed);
  }

  Future<void> clearLocalForSignOut() async {
    await clearHistory();
  }
}

final aiChatProvider =
    NotifierProvider<AiChatNotifier, List<Map<String, String>>>(
  AiChatNotifier.new,
);
