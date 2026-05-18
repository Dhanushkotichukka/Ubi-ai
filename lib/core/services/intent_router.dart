import 'dart:convert';
import 'groq_service.dart';

enum IntentType {
  weather,
  chat,
  control,
  remember, // Store memory
  recall,   // Query memory
  addTask,  // Schedule reminder
  navigation, // Open specific screens
  edit,     // "Change this to..."
  select,   // "Open the first one"
  save,     // "Save it"
  cancel,   // "Cancel"
  unknown,
}

class Intent {
  final IntentType type;
  final Map<String, dynamic> params;
  final String rawResponse; // The actual chat response if type is chat
  final String userQuery; 

  Intent({required this.type, required this.params, this.rawResponse = '', required this.userQuery});

  @override
  String toString() => 'Intent(type: \$type, params: \$params, query: "\$userQuery")';
}

class IntentRouter {
  final GroqService _groqService;

  IntentRouter(this._groqService);

  Future<Intent> route(String prompt, {String contextText = ''}) async {
    final now = DateTime.now();
    
    // 1. System Prompt to force structured output/classification
    final systemPrompt = '''
You are the Intent Router for UBI — an advanced voice-first AI Operating System.
Date/Time: $now

CURRENT CONTEXT:
$contextText

TASK: Classify the user's voice input into ONE of the intent types below. Return ONLY valid JSON. No markdown, no explanation.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
INTENT TYPES:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

NAVIGATION — open screens or websites
  "go home" → {"intent":"NAVIGATION","params":{"target":"HOME"}}
  "open memories", "my notes" → {"intent":"NAVIGATION","params":{"target":"MEMORIES"}}
  "open vault" → {"intent":"NAVIGATION","params":{"target":"VAULT"}}
  "chat history" → {"intent":"NAVIGATION","params":{"target":"CHAT"}}
  "open browser", "open web" → {"intent":"NAVIGATION","params":{"target":"BROWSER","url":"https://google.com"}}
  "open youtube", "go to youtube" → {"intent":"NAVIGATION","params":{"target":"YOUTUBE","url":"https://youtube.com"}}
  "search X on youtube" → {"intent":"NAVIGATION","params":{"target":"YOUTUBE","query":"X","url":"https://www.youtube.com/results?search_query=X"}}
  "search X on google", "google X" → {"intent":"NAVIGATION","params":{"target":"GOOGLE","query":"X","url":"https://www.google.com/search?q=X"}}
  "open X.com" → {"intent":"NAVIGATION","params":{"target":"BROWSER","url":"https://X.com"}}

  ⚠️ CONTEXT RULE: If user says "search X" (no platform mentioned), check CONTEXT URL:
  - URL contains "youtube.com" → NAVIGATION with target:YOUTUBE, query:X
  - URL contains "github.com"  → NAVIGATION with target:GITHUB,  query:X
  - Otherwise → NAVIGATION with target:GOOGLE, query:X

REMEMBER — store user data to memory
  "remember my password is abc" → {"intent":"REMEMBER","params":{"content":"password is abc","is_secure":true}}
  "note that I prefer dark mode" → {"intent":"REMEMBER","params":{"content":"prefers dark mode","is_secure":false}}

RECALL — explicitly search stored memories
  "what did I save", "search my notes for X", "what's my password" → {"intent":"RECALL","params":{"query":"X"}}

ADD_TASK — schedule a reminder
  "remind me to X at Y" → {"intent":"ADD_TASK","params":{"title":"X","time":"Y"}}

CONTROL — interact with elements on the CURRENT screen or browser
  "click on X", "tap X", "select X", "open X" (when in browser) → {"intent":"CONTROL","params":{"action":"click","target":"X"}}
  "click the first channel / result / video" → {"intent":"CONTROL","params":{"action":"click","target":"first channel"}}
  "scroll down / up / to top / to bottom" → {"intent":"CONTROL","params":{"action":"scroll","target":"down"}}

CHAT — everything else: conversation, questions, identity, greetings
  "what is my name", "who am I", "how are you", "tell me a joke", "what time is it" → {"intent":"CHAT","params":{}}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
RULES:
1. Return ONLY valid JSON. No markdown, no prose.
2. NAVIGATION: always include "url" when opening a website.
3. CHAT: include a "response" field with a concise reply (under 2 sentences).
4. If the input is ambiguous between CONTROL and NAVIGATION, prefer CONTROL if browser is open.
5. RECALL is ONLY for explicit memory searches. General questions go to CHAT.

OUTPUT: {"intent":"<TYPE>","params":{...},"response":"<only for CHAT>"}
''';

    try {
      final jsonResponse = await _groqService.generateCompletion(
        prompt: prompt,
        systemPrompt: systemPrompt,
      );

      // Clean up potential markdown code blocks
      var cleanJson = jsonResponse.replaceAll('```json', '').replaceAll('```', '').trim();
      // Sometimes models add extra text, try to find the first { and last }
      final startIndex = cleanJson.indexOf('{');
      final endIndex = cleanJson.lastIndexOf('}');
      if (startIndex != -1 && endIndex != -1) {
        cleanJson = cleanJson.substring(startIndex, endIndex + 1);
      }
      
      final Map<String, dynamic> data = jsonDecode(cleanJson);
      
      final typeStr = (data['intent'] ?? data['type'])?.toString().toUpperCase();
      final params = data['params'] as Map<String, dynamic>? ?? {};
      final responseText = data['response']?.toString() ?? '';

      IntentType type;
      switch (typeStr) {
        case 'WEATHER': type = IntentType.weather; break;
        case 'NAVIGATION': type = IntentType.navigation; break;
        case 'CONTROL': type = IntentType.control; break;
        case 'REMEMBER': type = IntentType.remember; break;
        case 'RECALL': type = IntentType.recall; break;
        case 'ADD_TASK': type = IntentType.addTask; break;
        case 'CHAT': type = IntentType.chat; break;
        case 'SELECT': type = IntentType.select; break;
        case 'EDIT': type = IntentType.edit; break;
        case 'SAVE': type = IntentType.save; break;
        case 'CANCEL': type = IntentType.cancel; break;
        default: type = IntentType.unknown;
      }

      return Intent(type: type, params: params, rawResponse: responseText, userQuery: prompt);

    } catch (e) {
      // Fallback to basic chat if routing fails
      return Intent(type: IntentType.chat, params: {}, rawResponse: "I'm having trouble processing that logic. Let's just chat. (Error: \$e)", userQuery: prompt);
    }
  }
}
