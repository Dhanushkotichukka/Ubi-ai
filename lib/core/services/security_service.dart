import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'security_service.g.dart';

@Riverpod(keepAlive: true)
SecurityService securityService(SecurityServiceRef ref) => SecurityService();

class SecurityService {
  // Hardcoded base PIN for now (User requested 1-2-3-4)
  static const String _basePin = "1234";

  /// Verifies the input PIN against the Time-Based Logic
  /// Morning (6-12): +1
  /// Afternoon (12-5): +2
  /// Evening/Night (5-6): +3
  bool verifyPin(String inputPin) {
    final now = DateTime.now();
    final hour = now.hour;
    
    int offset = 0;
    String period = "";

    if (hour >= 6 && hour < 12) {
      offset = 1; // Morning
      period = "Morning";
    } else if (hour >= 12 && hour < 17) {
      offset = 2; // Afternoon
      period = "Afternoon";
    } else {
      offset = 3; // Evening/Night
      period = "Evening/Night";
    }

    final expectedPin = "$_basePin$offset";
    
    debugPrint("🔐 SECURITY CHECK: Period=$period ($offset). Expected=$expectedPin. Input=$inputPin");
    
    return inputPin == expectedPin;
  }
  
  /// Returns the current requirement description (for UI hints if needed)
  String getHint() {
    final now = DateTime.now();
    final hour = now.hour;
    if (hour >= 6 && hour < 12) return "Morning: Add 1";
    if (hour >= 12 && hour < 17) return "Afternoon: Add 2";
    return "Night: Add 3";
  }
}
