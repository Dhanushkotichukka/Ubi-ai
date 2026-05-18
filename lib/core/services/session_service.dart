import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

// Manual Provider (Bypassing Generator)
final sessionManagerProvider = Provider<SessionManager>((ref) => SessionManager());

class SessionManager {
  final _supabase = Supabase.instance.client;
  final _uuid = const Uuid();
  
  String? _currentSessionId;
  DateTime? _sessionStartTime;
  
  String get currentSessionId => _currentSessionId ?? _uuid.v4(); // Fallback if not init

  Future<void> initSession() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return; // Wait for auth?

      _currentSessionId = _uuid.v4();
      _sessionStartTime = DateTime.now();
      
      final title = "Session ${_sessionStartTime.toString().split('.')[0]}";

      await _supabase.from('chat_sessions').insert({
        'id': _currentSessionId,
        'user_id': user.id,
        'title': title,
        'started_at': _sessionStartTime!.toIso8601String(),
        'is_voice_session': false, // Can update later
      });
      
      print("✅ Session Initialized: $_currentSessionId");
    } catch (e) {
      print("❌ Failed to init session: $e");
      // Fallback: just generate an ID locally so chat still works
      _currentSessionId ??= _uuid.v4(); 
    }
  }
}
