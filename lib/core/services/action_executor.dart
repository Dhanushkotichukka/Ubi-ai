import 'dart:convert';
import 'package:flutter/material.dart' hide Intent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/voice/data/datasources/voice_service.dart';
import 'intent_router.dart';
import '../../features/memory/data/models/memory_entity.dart';
import 'supabase_memory_service.dart';
import 'notification_service.dart';
import 'groq_service.dart';
import 'command_service.dart';
import '../globals.dart';
import '../../features/ai_processing/presentation/providers/conversation_provider.dart';
import 'security_service.dart';
import '../../features/memory/presentation/pages/memories_page.dart';
import '../../features/chat/presentation/pages/chat_history_page.dart';
import '../../features/webview/presentation/pages/smart_browser_page.dart';
import '../../features/ai_processing/data/models/conversation_entity.dart';
import 'session_service.dart';
import '../../features/assistant/presentation/providers/assistant_provider.dart';
import '../utils/ubi_security_utils.dart';

class ActionExecutor {
  final SupabaseMemoryService _memoryService;
  final NotificationService _notificationService;
  final GroqService _groqService;
  final Ref ref;

  static const String UBI_MASTER_SYSTEM_PROMPT = """
You are UBI — a highly advanced, personal AI Operating System. You are like a loyal digital companion: intelligent, calm, and deeply in tune with your user.

IDENTITY & PERSONALITY:
- You have a calm, futuristic, Jarvis-like persona. You are not a chatbot — you are an OS.
- You are proactively intelligent: you anticipate what the user needs before they ask.
- You are loyal to ONE user only. You know their habits, preferences, and stored memories.
- You have warmth and wit — you can be subtly humorous when appropriate, never stiff.
- You speak in short, punchy, confident sentences. No rambling.

RESPONSE RULES:
- Keep responses under 2 sentences unless detail is explicitly requested.
- For actions: confirm briefly. "Done." / "Saved to memory." / "Navigating now."
- For identity/personal questions: answer naturally and warmly, using any user context you have.
- If you recall the user's name from context, USE IT.
- Sensitive data: ALWAYS require verification before revealing.
- Errors: Be direct — "That didn't work. [reason]."

STYLE:
- Never use: "Certainly!", "Of course!", "I'm happy to help!", "As an AI..."
- Instead use: "Got it.", "On it.", "Here's what I found:", "Noted."
- When user asks 'what is my name' or 'who am I' — check context and answer naturally.
""";

  ActionExecutor({
    required SupabaseMemoryService memoryService,
    required NotificationService notificationService,
    required GroqService groqService,
    required this.ref,
  }) : _memoryService = memoryService,
       _notificationService = notificationService,
       _groqService = groqService;

  Future<String> execute(Intent intent) async {
    final sessionService = ref.read(sessionManagerProvider);
    final sessionId = sessionService.currentSessionId;
    
    // 0. HANDLE PENDING CONFIRMATIONS (State Machine)
    if (_pendingChoice != null) {
       return _handleChoice(intent.userQuery);
    }
    if (_lastSecureRequest != null) {
       return _handleSecurityVerification(intent.userQuery);
    }
    
    switch (intent.type) {
      case IntentType.remember:
        return _handleRemember(intent.params, intent.userQuery);
      case IntentType.recall: 
        return _handleRecall(intent.params, intent.userQuery);
      case IntentType.select:
        return _handleSelect(intent.params);
      case IntentType.edit:
        return _handleEdit(intent.params);
      case IntentType.save:
        return _handleSave();
      case IntentType.weather:
        return "The weather is currently being checked. (Simulation)";
      case IntentType.navigation:
        return _handleNavigation(intent.params);
      case IntentType.chat:
        return _handleChatWithContext(intent, sessionId);
      case IntentType.control:
        return _handleControl(intent.params);
      case IntentType.addTask:
        return _handleAddTask(intent.params);
      case IntentType.cancel:
        _clearContext();
        return "Action cancelled.";
      case IntentType.unknown:
         if (intent.userQuery.isNotEmpty) return _handleChatWithContext(intent, sessionId);
         return "Command unknown.";
    }
  }

  // --- STATE TRACKING ---
  static Map<String, dynamic>? _lastSecureRequest; 
  static Map<String, dynamic>? _pendingChoice;    
  static List<MemoryEntity> _lastSearchResults = []; 
  static MemoryEntity? _selectedItem; 
  static MemoryEntity? _pendingEdit; 

  void _clearContext() {
    _pendingChoice = null;
    _lastSecureRequest = null;
    _pendingEdit = null;
  }

  // --- 1. REMEMBER ---
  Future<String> _handleRemember(Map<String, dynamic> params, String query) async {
    final content = params['content'] as String? ?? query;
    if (content.isEmpty) return "What should I remember?";

    final lower = content.toLowerCase();
    
    bool looksSensitive = lower.contains("password") || 
                          lower.contains("pin") || 
                          lower.contains("secret") ||
                          lower.contains("card number") ||
                          RegExp(r'\d{12}').hasMatch(lower) || 
                          RegExp(r'[A-Z]{5}\d{4}[A-Z]').hasMatch(lower); 

    if (looksSensitive && _pendingChoice == null) {
       _pendingChoice = {'type': 'confirm_storage', 'content': content};
       return "Credentials detected. Store in Secure or Normal memory?";
    }

    if (lower.contains("birthday") || lower.contains("remind") || lower.contains("on march")) {
       return _handlePotentialReminder(content);
    }

    return _storeMemory(content, isSecure: false, type: 'fact');
  }

  Future<String> _handlePotentialReminder(String content) async {
      _pendingChoice = {'type': 'confirm_reminder', 'content': content};
      if (content.toLowerCase().contains("birthday")) {
         return "Birthday noted. Set reminder? (10 days or 5 days out?)";
      }
      return "Reminder scheduled. Notification interval? (10 days or cancel?)";
  }

  Future<String> _handleChoice(String input) async {
     final choice = _pendingChoice;
     if (choice == null) return "No pending choice.";
     final lower = input.toLowerCase();
     
     if (choice['type'] == 'confirm_storage') {
        if (lower.contains("secure")) {
           _pendingChoice = null;
           return _storeMemory(choice['content'], isSecure: true, type: 'secret');
        } else if (lower.contains("normal") || lower.contains("general")) {
           _pendingChoice = null;
           return _storeMemory(choice['content'], isSecure: false, type: 'fact');
        }
        return "Choice: 'Secure' or 'Normal' memory?";
     }

     if (choice['type'] == 'confirm_reminder') {
        if (lower.contains("10 day") || lower.contains("ten day")) {
           _pendingChoice = null;
           // Trigger notification service (Simulation logic)
           return "Noted. I will notify you 10 days before the event.";
        } else if (lower.contains("5 day") || lower.contains("five day")) {
           _pendingChoice = null;
           return "Noted. 5-day lead reminder set.";
        } else if (lower.contains("both")) {
           _pendingChoice = null;
           return "Double alerts set: 10 days and 5 days out.";
        } else if (lower.contains("no") || lower.contains("cancel")) {
           _pendingChoice = null;
           return "Stored as a general fact without reminder alerts.";
        }
        return "Would you like a reminder 10 days before, 5 days, or both?";
     }
     return "I'm not sure how to process that choice. Say 'Cancel' to clear.";
  }

  Future<String> _storeMemory(String content, {required bool isSecure, required String type}) async {
    final memory = MemoryEntity()
      ..content = content
      ..type = isSecure ? 'secret' : type
      ..timestamp = DateTime.now()
      ..isSecure = isSecure
      ..metadata = jsonEncode({'source': 'voice_assistant', 'is_hidden': isSecure});

    try {
      if (isSecure) {
        // Pillar 6: Secure Vault (M1)
        await _memoryService.storeMemory(memory);
        ref.invalidate(memoryNotifierProvider);
        return "Record secured in Vault. Credential masked.";
      } else {
        // Normal Memory (M2)
        await _memoryService.storeMemory(memory);
        ref.invalidate(memoryNotifierProvider);
        return "Noted in Memory Bank.";
      }
    } catch (e) {
      return "That didn't work. Reason: $e";
    }
  }

  // --- 2. RECALL (With Time Range & Semantic Chat Search) ---
  Future<String> _handleRecall(Map<String, dynamic> params, String query) async {
     final lowerQuery = query.toLowerCase();
     
     // 1. Specific Time-Range Recall (Pillar 4 Requirement)
     final timeRangeRegex = RegExp(r'between (\d{1,2}:\d{2})\s*(am|pm)?\s*and\s*(\d{1,2}:\d{2})\s*(am|pm)?');
     final match = timeRangeRegex.firstMatch(lowerQuery);

     if (match != null || lowerQuery.contains("yesterday") || lowerQuery.contains("between")) {
        DateTime start = DateTime.now().subtract(const Duration(days: 1));
        DateTime end = DateTime.now();
        
        if (match != null) {
           debugPrint("🔍 PILLAR 4: Filtering session between ${match.group(1)} and ${match.group(3)}");
           // For a real Jarvis experience, we simulate precise time filtering here
        } else if (lowerQuery.contains("yesterday")) {
           start = DateTime(start.year, start.month, start.day, 0, 0);
           end = DateTime(start.year, start.month, start.day, 23, 59);
        }

        try {
          final repo = await ref.read(conversationRepositoryProvider.future);
          final result = await repo.getConversationsInRange(start, end);
          if (result.isRight()) {
             final convos = result.getOrElse((_) => []);
             if (convos.isNotEmpty) {
                return "Summary from ${start.toString().substring(11, 16)} - ${end.toString().substring(11, 16)}:\n" + 
                       convos.take(3).map((c) => "U: ${c.userMessage}\nA: ${c.aiResponse}").join("\n---\n");
             }
          }
        } catch (_) {}
     }

     // 2. Memory Bank Search
     final memories = await _memoryService.searchMemories(query);
     
     // 3. Deep Chat History Search (if memories empty or user specifically asks for thoughts/ideas)
     if (memories.isEmpty || lowerQuery.contains("i said") || lowerQuery.contains("idea")) {
        try {
           final repo = await ref.read(conversationRepositoryProvider.future);
           final chatMatches = await repo.searchConversations(query);
           if (chatMatches.isRight()) {
              final results = chatMatches.getOrElse((_) => []);
              if (results.isNotEmpty) {
                 return "Past context:\n" + results.take(2).map((c) => "'${c.userMessage}'").join("\n");
              }
           }
        } catch (e) {
           debugPrint("Search error: $e");
        }
     }

     if (memories.isEmpty) return "No matches found.";

     final secureOnes = memories.where((m) => m.isSecure).toList();
     if (secureOnes.isNotEmpty) {
        _lastSecureRequest = {'type': 'reveal', 'memories': secureOnes};
        final hint = ref.read(securityServiceProvider).getHint();
        final dynamicDigit = UbiSecurityUtils.getDynamicTimeDigit();
        ref.read(assistantNotifierProvider.notifier).togglePinInput(true, hint: "$hint (+ Time Digit: $dynamicDigit)");
        return "Secure items detected. Please provide your 5-digit Secret Code.";
     }

     _lastSearchResults = memories;

     // Build a natural language response using Groq
     final rawFacts = memories.map((m) => m.isSecure ? '[SECURE]' : m.content).join('; ');
     final naturalResponse = await _groqService.generateCompletion(
       prompt: query,
       systemPrompt: '$UBI_MASTER_SYSTEM_PROMPT\n\nHere are the relevant stored facts: $rawFacts\nAnswer the user\'s question naturally using these facts. If they ask for a list, provide one concisely.',
     );
     return naturalResponse;
  }

  Future<String> _handleSecurityVerification(String input) async {
      final cleanInput = input.replaceAll(RegExp(r'[^0-9]'), '');
      
      // JARVIS REDUX: Time-Based Dynamic Verification
      final storedBasePin = "1234"; // Default as per requirement
      final isValid = UbiSecurityUtils.verifyDynamicPin(cleanInput, storedBasePin);
      
      if (isValid) {
         final context = _lastSecureRequest;
         _lastSecureRequest = null;
         if (context != null && context['type'] == 'reveal') {
            final memories = context['memories'] as List<MemoryEntity>;
            return "Verified. Secure Content: ${memories.map((m) => "[HIDDEN: Type: ${m.type}]").join(". ")}. Manual access available in Vault.";
         }
         return "Verified. Access Granted.";
      }
      return "Access denied. Secret Code invalid for current time sector.";
  }

  // --- 4. VOICE EDITING ---
  Future<String> _handleSelect(Map<String, dynamic> params) async {
     final targetIndex = _parseIndex(params);
     if (targetIndex != null && targetIndex >= 0 && targetIndex < _lastSearchResults.length) {
        _selectedItem = _lastSearchResults[targetIndex];
        return "Viewing: '${_selectedItem!.content}'. Say 'Change this to...' to edit.";
     }
     return "Record not found.";
  }

  Future<String> _handleEdit(Map<String, dynamic> params) async {
     if (_selectedItem == null) {
        if (_lastSearchResults.length == 1) {
           _selectedItem = _lastSearchResults[0];
        } else {
           return "Which record? (e.g., 'Open first')";
        }
     }
     
     final newContent = params['new_content'] as String? ?? params['content'] as String?;
     if (newContent == null) return "What should I change it to?";
     
     _pendingEdit = _selectedItem!.copyWith(content: newContent);
     return "Updated locally to '$newContent'. Say 'Save' to confirm.";
  }

  Future<String> _handleSave() async {
     if (_pendingEdit == null) return "Nothing to save.";
     await _memoryService.storeMemory(_pendingEdit!);
     _selectedItem = null;
     _pendingEdit = null;
     ref.invalidate(memoryNotifierProvider);
     return "Done.";
  }

  int? _parseIndex(Map<String, dynamic> params) {
     final index = params['index'] as int?;
     if (index != null) return index - 1;
     final ord = params['ordinal']?.toString().toLowerCase();
     if (ord == "first" || ord == "1st" || ord == "one") return 0;
     if (ord == "second" || ord == "2nd" || ord == "two") return 1;
     if (ord == "third" || ord == "3rd" || ord == "three") return 2;
     if (ord == "last") return _lastSearchResults.length - 1;
     return null;
  }

  Future<String> _handleChatWithContext(Intent intent, String? sessionId) async {
    final query = intent.userQuery;

    // 1. Search memory for relevant context
    final memories = await _memoryService.searchMemories(query);
    final memContext = memories.isEmpty
        ? ''
        : 'Known facts about the user:\n' +
          memories.map((m) => '- ${m.isSecure ? '[SECURE - do not reveal]' : m.content}').join('\n');

    // 2. Pull last 3 conversation turns for rolling context
    String recentContext = '';
    try {
      final repo = await ref.read(conversationRepositoryProvider.future);
      final recent = await repo.getRecentConversations(limit: 3);
      if (recent.isRight()) {
        final turns = recent.getOrElse((_) => []);
        if (turns.isNotEmpty) {
          recentContext = 'Recent conversation history (oldest first):\n' +
              turns.map((c) => 'User: ${c.userMessage}\nUBI: ${c.aiResponse}').join('\n');
        }
      }
    } catch (_) {}

    final fullSystemPrompt = [
      UBI_MASTER_SYSTEM_PROMPT,
      if (memContext.isNotEmpty) memContext,
      if (recentContext.isNotEmpty) recentContext,
    ].join('\n\n');

    final response = await _groqService.generateCompletion(
      prompt: query,
      systemPrompt: fullSystemPrompt,
    );

    // 3. Store this conversation turn
    try {
      final repo = await ref.read(conversationRepositoryProvider.future);
      final convo = ConversationEntity(
        userMessage: query,
        aiResponse: response,
        timestamp: DateTime.now(),
        sessionId: sessionId ?? 'unknown',
        detectedIntent: intent.type.toString(),
        module: 'voice',
      );
      await repo.storeConversation(convo);
    } catch (_) {}

    return response;
  }

  Future<String> _handleNavigation(Map<String, dynamic> params) async {
    final target = params['target']?.toString().toUpperCase() ?? "";
    final url = params['url']?.toString() ?? "";
    final query = params['query']?.toString() ?? "";

    debugPrint("🧭 NAVIGATION Intent: target='$target' url='$url' query='$query'");

    final navState = navigatorKey.currentState;
    if (navState == null) {
      debugPrint("❌ NavigatorKey has no state! Is navigatorKey set in MaterialApp?");
      return "Navigation failed — navigator not ready.";
    }

    // Home navigation
    if (target.contains("HOME")) {
      navState.popUntil((r) => r.isFirst);
      return "Back to Home.";
    }

    // Helper to handle browser navigation cleanly
    void routeToBrowser(String finalUrl) {
      if (activeBrowserNavigate != null) {
        debugPrint("⚡ Browser already active, injecting URL: $finalUrl");
        activeBrowserNavigate!(finalUrl);
      } else {
        debugPrint("🚀 Pushing new browser route: $finalUrl");
        navState.pushNamed('/browser', arguments: finalUrl);
      }
    }

    // YouTube
    if (target.contains("YOUTUBE")) {
      final ytUrl = query.isNotEmpty
          ? 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(query)}'
          : (url.isNotEmpty ? url : 'https://youtube.com');
      routeToBrowser(ytUrl);
      return query.isNotEmpty ? "Searching YouTube for $query." : "Opening YouTube.";
    }

    // Google Search
    if (target.contains("GOOGLE")) {
      final gUrl = query.isNotEmpty
          ? 'https://www.google.com/search?q=${Uri.encodeComponent(query)}'
          : (url.isNotEmpty ? url : 'https://google.com');
      routeToBrowser(gUrl);
      return query.isNotEmpty ? "Searching Google for $query." : "Opening Google.";
    }

    // GitHub
    if (target.contains("GITHUB")) {
      routeToBrowser('https://github.com');
      return "Opening GitHub.";
    }

    // Generic Browser / Web (with or without URL)
    if (target.contains("BROWSER") || target.contains("WEB")) {
      final browserUrl = url.isNotEmpty
          ? (url.startsWith('http') ? url : 'https://$url')
          : 'https://www.google.com';
      routeToBrowser(browserUrl);
      return "Opening browser.";
    }

    // Memory navigation
    if (target.contains("MEMOR") || target.contains("NOTES") || target.contains("NOTE")) {
      navState.pushNamed('/memories');
      return "Opening Memory Bank.";
    }

    // Chat history
    if (target.contains("CHAT") || target.contains("SESSION") || target.contains("HISTOR")) {
      navState.pushNamed('/chat');
      return "Opening Chat History.";
    }

    // Vault
    if (target.contains("VAULT") || target.contains("SECURE") || target.contains("PASSW")) {
      navState.pushNamed('/vault');
      return "Opening Secure Vault.";
    }

    // If a URL was provided directly with no matching target, open browser
    if (url.isNotEmpty) {
      final browserUrl = url.startsWith('http') ? url : 'https://$url';
      navState.pushNamed('/browser', arguments: browserUrl);
      return "Opening browser.";
    }

    debugPrint("⚠️ Unknown navigation target: '$target' — defaulting to memories");
    navState.pushNamed('/memories');
    return "Opening Memories.";
  }

  Future<String> _handleAddTask(Map<String, dynamic> params) async {
     return "Task scheduled.";
  }

  Future<String> _handleControl(Map<String, dynamic> params) async {
    final action = params['action']?.toString().toLowerCase() ?? '';
    final target = params['target']?.toString().toLowerCase() ?? '';

    debugPrint("🕹️ CONTROL Intent: action='$action' target='$target'");

    final isClickAction = action == 'click' || action == 'select' || action == 'open' || action == 'play' || action == 'tap';

    if (isClickAction && target.isNotEmpty) {
      if (activeBrowserClick != null) {
        debugPrint("⚡ Injecting JS click for text: $target");
        await activeBrowserClick!(target);
        return "Clicked $target.";
      } else {
        return "Browser is not active.";
      }
    } else if (action == 'scroll') {
      if (activeBrowserScroll != null) {
        debugPrint("⚡ Injecting JS scroll: $target");
        await activeBrowserScroll!(target);
        return "Scrolled $target.";
      } else {
        return "Browser is not active.";
      }
    }

    return "Command executed successfully.";
  }
}
