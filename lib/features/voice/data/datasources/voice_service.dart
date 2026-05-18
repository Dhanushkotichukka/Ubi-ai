import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter/material.dart';

part 'voice_service.g.dart';

@Riverpod(keepAlive: true)
VoiceService voiceDataSource(VoiceDataSourceRef ref) => VoiceService();

class VoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;
  VoidCallback? _onListeningTimeout;
  bool _isListeningActive = false;
  DateTime? _lastTimeoutCall;
  
  bool _isStopping = false;
  bool _isStarting = false;
  bool _isExplicitStop = false;
  
  Future<bool> init() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speech.initialize(
        onError: (error) {
           debugPrint("🎤 Speech Error: ${error.errorMsg} (permanent: ${error.permanent})");
           _isListeningActive = false;
           _isStarting = false; 
           
           // AUTO-RESTART on common Android errors (no match, timeout, network)
           // IGNORE error_busy (7) and error_client (5) as they are transient (Wait longer for busy)
           if (error.errorMsg == "error_no_match" || 
               error.errorMsg == "error_speech_timeout" ||
               error.errorMsg == "error_network" ||
               error.errorMsg == "error_busy" ||
               error.errorMsg == "error_client" || 
               error.errorMsg == "error_server") {
                 
              final delay = (error.errorMsg == "error_busy" || error.errorMsg == "error_client") ? 1500 : 500;
              debugPrint("🔄 Retryable error (${error.errorMsg}) - restarting listening in ${delay}ms...");
              
              if (_onListeningTimeout != null && !_isExplicitStop) {
                  Future.delayed(Duration(milliseconds: delay), () {
                     if (!_isExplicitStop) _onListeningTimeout!();
                  });
              }
           }
        },
        onStatus: (status) {
          debugPrint("Speech Status: $status");
          
          if (status == 'done') {
            _isListeningActive = false;
            _isStarting = false;
            debugPrint("🎤 Speech Status: DONE (Timeout? $_onListeningTimeout, ExplicitStop? $_isExplicitStop, Stopping? $_isStopping)");
            
            // Wait longer before auto-restarting on DONE to prevent error_busy loop
            if (_onListeningTimeout != null && !_isExplicitStop && !_isStopping) {
               Future.delayed(const Duration(milliseconds: 1000), () {
                  if (!_isExplicitStop && !_isStopping && !_isListeningActive) {
                     debugPrint("🔄 Auto-restarting listener after DONE status");
                     if (_onListeningTimeout != null) _onListeningTimeout!(); 
                  }
               });
            }
          } else if (status == 'listening') {
            _isListeningActive = true;
            _isStarting = false;
          } else if (status == 'notListening') {
             _isListeningActive = false;
             _isStarting = false;
          }
        },
      );
      await _tts.setLanguage("en-US");
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint("❌ Voice Init Error: $e");
      _isInitialized = false;
    }
    
    debugPrint("🎤 VoiceService Init Result: $_isInitialized");
    return _isInitialized;
  }
  
  Future<void> startListening({
    required Function(String text, bool isFinal) onResult,
    VoidCallback? onTimeout,
  }) async {
    // GUARD: Wait if busy stopping/starting to prevent drops
    int retries = 0;
    while ((_isStarting || _isStopping) && retries < 15) {
       await Future.delayed(const Duration(milliseconds: 100));
       retries++;
    }

    if (_isStarting || _isStopping) {
       debugPrint("⚠️ VoiceService Stuck ($_isStarting/$_isStopping) - Forcing reset flags");
       _isStarting = false;
       _isStopping = false;
    }
    
    _isStarting = true;
    
    // Ensure initialized
    if (!_isInitialized || !_speech.isAvailable) {
       debugPrint("🔄 VoiceService: (Re)Initializing before listen...");
       await init();
    }
    
    _onListeningTimeout = onTimeout;
    _isExplicitStop = false; 
    
    if (_speech.isAvailable) {
      debugPrint("VoiceService: Starting listen session...");
      try {
        await _speech.listen(
          onResult: (result) {
            if (result.recognizedWords.isNotEmpty) {
               onResult(result.recognizedWords, result.finalResult);
            }
          },
          listenFor: const Duration(minutes: 10),
          pauseFor: const Duration(seconds: 15), 
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        );
      } catch (e) {
         debugPrint("Listen Start Error: $e");
         _isStarting = false;
         if (onTimeout != null) Future.delayed(const Duration(milliseconds: 500), onTimeout);
      }
    } else {
      debugPrint("❌ Speech recognition still unavailable.");
      _isStarting = false;
      if (onTimeout != null) Future.delayed(const Duration(seconds: 1), onTimeout);
    }
  }

  Future<void> stopListening() async {
    if (_isStopping) return;
    _isStopping = true;
    _isExplicitStop = true;
    _onListeningTimeout = null; // Prevent auto-restart callbacks
    
    try {
      await _speech.stop();
    } catch (e) {
      debugPrint("Stop Error: $e");
    } finally {
      _isStopping = false;
      _isListeningActive = false;
    }
  }

  Future<void> speak(String text) async {
    if (text.isNotEmpty) {
      debugPrint("🔊 TTS: Starting speech -> '$text'");
      await _tts.stop(); // Stop any current speech
      await _tts.speak(text);
    }
  }

  Future<void> stop() async {
    await _tts.stop();
  }

  void setCompletionHandler(VoidCallback callback) {
    _tts.setCompletionHandler(() {
       debugPrint("✅ TTS: Speech Completed.");
       callback();
    });
  }
}
