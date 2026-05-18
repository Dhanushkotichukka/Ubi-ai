import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../domain/entities/assistant_status.dart';
import '../../../voice/data/datasources/voice_service.dart';
import '../../../ai_processing/data/datasources/ai_service.dart';
import '../../../ai_processing/presentation/providers/conversation_provider.dart';
import '../../../../core/services/command_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/service_providers.dart';
import '../../../../core/services/intent_router.dart';
import '../../../../features/memory/presentation/providers/memory_provider.dart';
import '../../../../core/globals.dart'; // For navigatorKey
import '../../../webview/presentation/pages/smart_browser_page.dart';

import 'dart:async';

part 'assistant_provider.g.dart';

@Riverpod(keepAlive: true)
class AssistantNotifier extends _$AssistantNotifier {
  
  // Timer to implement "Jarvis Mode" smart wait (5-10s before processing)
  static Timer? _debounceTimer;
  static Timer? _securityTimer; 
  
  // Persistent speech state (survives engine restarts)
  String _bufferedTranscript = "";
  DateTime? _lastSpeechTime;
  int _restartCount = 0; 

  @override
  AssistantStatus build() {
    _loadSavedPosition();
    return const AssistantStatus();
  }
  
  // Load saved position
  Future<void> _loadSavedPosition() async {
    final prefs = await SharedPreferences.getInstance();
    final x = prefs.getDouble('assistant_position_x');
    final y = prefs.getDouble('assistant_position_y');
    if (x != null && y != null) {
      state = state.copyWith(position: Offset(x, y));
    }
  }
  
  Future<void> _savePosition(Offset position) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('assistant_position_x', position.dx);
    await prefs.setDouble('assistant_position_y', position.dy);
  }
  
  // INIT: Called from main.dart or Home Page
  void init() {
      // Request permissions (Context-free if possible, or use navigatorKey)
      ref.read(notificationServiceProvider).requestPermissions();
      
      showAssistant();
      state = state.copyWith(
        animationState: AssistantAnimationState.passive,
        message: "UBI Online. How can I help?", // Jarvis-class greeting
        isStopped: false, // Start active by default
        isDormant: false,
        isVisible: true, 
        isPanelOpen: false,
      );
      
      // Start Passive Listener (Wake Word Only)
      debugPrint("🚀 JARVIS REDUX: Auto-starting Wake Word Listener...");
      startPassiveListening();
  }

  // --- TRANSITION LOCK: Prevents race conditions during state changes ---
  bool _isInTransition = false;

  // --- STAGE 1: PASSIVE LISTENING (Wake Word Only) ---
  Future<void> startPassiveListening() async {
    if (state.isDormant || _isInTransition) return; 
    
    _isInTransition = true;
    try {
      final voiceService = ref.read(voiceDataSourceProvider);
      
      state = state.copyWith(
        isSilentListening: true,
        isDormant: false,
        isStopped: true, 
        isVisible: true, 
        animationState: AssistantAnimationState.passive, 
        message: "Say 'Hey Ubi' or tap orb"
      );
      
      debugPrint("🔇 STAGE 1 (PASSIVE): Listening for wake words...");
      
      // Stop any existing session and give engine time to fully release
      await voiceService.stopListening();
      await Future.delayed(const Duration(milliseconds: 500));
      
      await voiceService.init();
      await voiceService.startListening(
        onResult: (text, isFinal) {
          if (!state.isSilentListening) return;
            
          if (_containsWakeWord(text)) {
            debugPrint("🎯 STAGE 1 -> STAGE 2: Wake Word Detected! '$text'");
            state = state.copyWith(isSilentListening: false, isStopped: false);
            startActiveListening();
          }
        },
        onTimeout: () {
          if (state.isSilentListening && !_isInTransition) {
            Future.delayed(const Duration(milliseconds: 800), () {
              if (state.isSilentListening) startPassiveListening();
            });
          }
        },
      );
    } catch (e) {
      debugPrint("❌ Stage 1 Error: $e - Retrying in 2s...");
      if (state.isSilentListening) {
        await Future.delayed(const Duration(seconds: 2));
        if (state.isSilentListening) startPassiveListening();
      }
    } finally {
      _isInTransition = false;
    }
  }

  // --- STAGE 2: ACTIVE LISTENING (Commands) ---
  Future<void> startActiveListening({bool duringInterruption = false}) async {
    if (state.isDormant) return;
    if (_isInTransition && !duringInterruption) return;

    _isInTransition = true;
    final voiceService = ref.read(voiceDataSourceProvider);

    if (!duringInterruption) {
      // Update state FIRST so UI shows immediately
      state = state.copyWith(
          animationState: AssistantAnimationState.activeListening, 
          message: "Listening...",
          isSilentListening: false,
          isStopped: false
      );
      debugPrint("🎤 STAGE 2 (ACTIVE): Starting command listener...");
      
      // Stop any previous session cleanly
      await voiceService.stopListening();
      await Future.delayed(const Duration(milliseconds: 400));
    } else {
      debugPrint("🗣️ STAGE 3 (BARGE-IN): Listening for 'Stop'/'Hey Ubi' during speech");
    }

    _isInTransition = false;
    
    await voiceService.init();
    await voiceService.startListening(
      onResult: (text, isFinal) {
        // --- STAGE 3: BARGE-IN HANDLING ---
        if (duringInterruption) {
          final lowerText = text.toLowerCase();
          if (lowerText.contains("stop") || lowerText.contains("quiet")) {
            ref.read(voiceDataSourceProvider).stop();
            voiceService.stopListening();
            startActiveListening(); 
            return;
          }
          if (_containsWakeWord(text)) {
            ref.read(voiceDataSourceProvider).stop(); 
            voiceService.stopListening();
            startActiveListening();
            return;
          }
          if (lowerText.contains("stop listening") || lowerText.contains("go to sleep")) {
            ref.read(voiceDataSourceProvider).stop(); 
            voiceService.stopListening();
            enterStoppedMode();
            return;
          }
          return;
        }
        
        // --- STAGE 2: NORMAL COMMAND HANDLING ---
        final cleanText = text.trim();
        if (cleanText.isEmpty) return;

        _lastSpeechTime = DateTime.now();
        
        if (cleanText.length > _bufferedTranscript.length || !cleanText.startsWith(_bufferedTranscript)) {
          _bufferedTranscript = cleanText;
        }

        // Update UI with live transcript
        state = state.copyWith(message: _bufferedTranscript);
        
        final lowerText = _bufferedTranscript.toLowerCase();
        
        if (lowerText.contains("stop listening") || lowerText.contains("go to sleep")) {
          _bufferedTranscript = ""; 
          voiceService.stopListening();
          enterStoppedMode();
          return;
        }

        // Process immediately on final result
        if (isFinal && _bufferedTranscript.isNotEmpty) {
          debugPrint("⚡ STAGE 2: Final result → Processing: $_bufferedTranscript");
          _debounceTimer?.cancel();
          final transcriptToProcess = _bufferedTranscript;
          _bufferedTranscript = ""; 
          voiceService.stopListening();
          processUserRequest(transcriptToProcess);
          return;
        }

        // 10-second debounce for partial results (smart pause detection)
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(seconds: 10), () {
          if (state.animationState == AssistantAnimationState.activeListening && _bufferedTranscript.isNotEmpty) {
            debugPrint("✅ 10s buffer expired. Processing: $_bufferedTranscript");
            final transcriptToProcess = _bufferedTranscript;
            _bufferedTranscript = ""; 
            voiceService.stopListening();
            processUserRequest(transcriptToProcess);
          }
        });
      },
      onTimeout: () {
        if (duringInterruption) {
          if (state.animationState == AssistantAnimationState.responding) {
            startActiveListening(duringInterruption: true);
          }
        } else {
          debugPrint("⏳ STAGE 2 TIMEOUT: Restarting active listener (buffer: '$_bufferedTranscript')");
          if (!state.isStopped && !state.isDormant) {
            startActiveListening();
          }
        }
      },
    );
  }

  // --- PROCESS REQUEST ---
  Future<void> processUserRequest(String text) async {
    if (text.isEmpty) return;
    
    // Explicit Stop Check
    if (text.toLowerCase().contains("stop listening")) {
         enterStoppedMode();
         return;
    }

    state = state.copyWith(
        animationState: AssistantAnimationState.thinking, 
        message: "Thinking..."
    );

    try {
      // 1. Intent Routing
      final intentRouter = ref.read(intentRouterProvider);
      
      // Determine context — include live page content when browser is active
      String screenContext = "User is on a native app screen.";
      if (activeBrowserClick != null) {
        final currentUrl = ref.read(browserUrlProvider);
        // Read visible content from the page for screen-awareness
        String pageContent = '';
        try {
          if (activeBrowserGetContent != null) {
            pageContent = await activeBrowserGetContent!();
          }
        } catch (_) {}

        screenContext = '''User is viewing the Smart Web Browser.
Current URL: $currentUrl
${pageContent.isNotEmpty ? 'Visible items on screen:\n$pageContent' : ''}

Commands available:
- "click on [text]" → CONTROL with action:click and target:[text]
- "play/select first/second/third video" → CONTROL with action:click and target:"first video"
- "scroll up/down" → CONTROL with action:scroll
- "search X" → NAVIGATION to the site they are already on
- If on youtube.com → search query goes to YouTube; if on github.com → to GitHub''';
      }
      
      final intent = await intentRouter.route(text, contextText: screenContext);

      // 2. Action Execution
      final actionExecutor = ref.read(actionExecutorProvider);
      state = state.copyWith(
          animationState: AssistantAnimationState.responding,
          message: "Processing..."
      );

      final responseText = await actionExecutor.execute(intent);
      debugPrint("🤖 UBI RESPONSE GENERATED: $responseText");
      
      if (intent.type == IntentType.remember) {
         ref.invalidate(memoryNotifierProvider);
      }

      // 3. Speak Response (Transition to Stage 3/4)
      _speakAndListen(responseText);
      
    } catch (e) {
       debugPrint("❌ Error processing request: $e");
       state = state.copyWith(message: "Error: $e", animationState: AssistantAnimationState.error);
       _speakAndListen("Something went wrong.");
    }
  }

  // --- STAGE 3 & 4: SPEAKING & CONTINUOUS LOOP ---
  void _speakAndListen(String text) {
      state = state.copyWith(
           animationState: AssistantAnimationState.responding,
           message: text
      );
      
      final voiceService = ref.read(voiceDataSourceProvider);
      
      // Start Speaking
      voiceService.speak(text);
      
      // Enable Barge-in Listening (Stage 3) - Jarvis Mode
      // We listen for "Stop" or "Quiet" while responding.
      startActiveListening(duringInterruption: true);
      
      // STAGE 4: LOOP BACK TO ACTIVE
      voiceService.setCompletionHandler(() {
           debugPrint("✅ STAGE 4: TTS Finished -> LOOPING to STAGE 2 (Active Listening)");
           
           // PILLAR 5: Security Auto-Hide (30s)
           if (text.startsWith("Verified")) {
              _securityTimer?.cancel();
              _securityTimer = Timer(const Duration(seconds: 30), () {
                 state = state.copyWith(message: "Hidden for security.");
              });
           }
           
           Future.delayed(const Duration(milliseconds: 500), () {
                if (!state.isStopped && !state.isDormant) {
                   debugPrint("🔄 AUTO-LOOP: Restarting Listening...");
                   startActiveListening(); 
                }
           });
      });
  }
  
  // Transition to Stopped Mode (Passive)
  Future<void> enterStoppedMode() async {
    debugPrint("⏸️ ENTERING STOPPED MODE (Passive)");
    _isInTransition = false; // Always unblock transition lock
    _debounceTimer?.cancel();
    _bufferedTranscript = "";
    
    final voiceService = ref.read(voiceDataSourceProvider);
    await voiceService.stopListening();
    await voiceService.stop(); 
    
    state = state.copyWith(
      isStopped: true,
      isSilentListening: false,
      isDormant: false,
      animationState: AssistantAnimationState.passive,
      message: "Tap orb or say 'Hey UBI'"
    );
    
    // Start Passive Listening after a clean delay
    Future.delayed(const Duration(milliseconds: 700), () => startPassiveListening());
  }

  // Helper: Check for Wake Word
  bool _containsWakeWord(String text) {
    final lowerText = text.toLowerCase().trim();
    if (lowerText.contains("hey ubi") || lowerText.contains("hello ubi") || 
        lowerText.contains("ok ubi") || lowerText.contains("hi ubi") ||
        lowerText.contains("hey ub") || lowerText.contains("hello ub") ||
        lowerText.contains("hi ub") || lowerText.contains("ok ub")) return true;
    
    // Support "Jarvis" since user mentioned it
    if (lowerText.contains("hey jarvis") || lowerText.contains("hello jarvis")) return true;

    // Pronunciation variations
    if (lowerText.contains("you be") || lowerText.contains("obi") || 
        lowerText.contains("yubi") || lowerText.contains("hubi")) return true;
    return false;
  }

  // Standard UI Methods
  void showMessage(String message) {
    state = state.copyWith(message: message, isVisible: true);
  }
  
  void clearMessage() {
     state = state.copyWith(message: null);
  }

  void togglePinInput(bool show, {String? hint}) {
    state = state.copyWith(showPinInput: show, secureHint: hint);
  }

  Future<void> submitPin(String pin) async {
    togglePinInput(false);
    await processUserRequest(pin); // Re-process as PIN
  }

  void showAssistant() => state = state.copyWith(isVisible: true);
  void hideAssistant() => state = state.copyWith(isVisible: false);
  void moveAssistant(Offset newPosition) {
    state = state.copyWith(position: newPosition);
    _savePosition(newPosition);
  }

  // --- JARVIS REDUX: Mini Panel Removed per Requirement ---
  void closePanel() {
    state = state.copyWith(isPanelOpen: false);
  }
}
