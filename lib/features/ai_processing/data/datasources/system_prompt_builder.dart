import '../models/conversation_entity.dart';

/// Builds comprehensive system prompts for the AI with full context
class SystemPromptBuilder {
  /// Build the complete system prompt with all context
  static String buildPrompt({
    required String currentScreen,
    List<ConversationEntity>? recentConversations,
    List<String>? relevantMemories,
  }) {
    final buffer = StringBuffer();
    
    // Core Identity
    buffer.writeln(_buildIdentity());
    buffer.writeln();
    
    // App Architecture & Capabilities
    buffer.writeln(_buildCapabilities());
    buffer.writeln();
    
    // Intent Detection Rules
    buffer.writeln(_buildIntentRules());
    buffer.writeln();
    
    // Current Context
    buffer.writeln(_buildCurrentContext(currentScreen));
    buffer.writeln();
    
    // Conversation History
    if (recentConversations != null && recentConversations.isNotEmpty) {
      buffer.writeln(_buildConversationHistory(recentConversations));
      buffer.writeln();
    }
    
    // Relevant Memories
    if (relevantMemories != null && relevantMemories.isNotEmpty) {
      buffer.writeln(_buildRelevantMemories(relevantMemories));
      buffer.writeln();
    }
    
    // Conversation Rules
    buffer.writeln(_buildConversationRules());
    
    return buffer.toString();
  }
  
  static String _buildIdentity() {
    return '''You are Ubi, a personal AI companion operating system. You are helpful, efficient, and proactive. You have a warm personality and remember past conversations to provide contextual assistance.''';
  }
  
  static String _buildCapabilities() {
    return '''CAPABILITIES & MODULES:
1. Secure Vault - Encrypted password/secret storage (requires biometric auth)
2. Memory Bank - Store ideas, notes, facts, and reminders
3. Voice Control - Fully hands-free operation with continuous listening
4. Navigation - Move between different app screens
5. Conversation Memory - Remember all past interactions

AVAILABLE COMMANDS:
- [COMMAND:OPEN_VAULT] - Open the secure vault
- [COMMAND:OPEN_MEMORY] - Navigate to memory bank screen
- [COMMAND:GO_BACK] - Return to previous screen
- [COMMAND:STORE_MEMORY:{content}] - Store information in memory bank
- [COMMAND:SEARCH_MEMORY:{query}] - Search for specific memories
- [COMMAND:STORE_TASK:{title}:{deadline}:{priority}] - Store a task with deadline (ISO date or relative) and priority
- [COMMAND:GET_TASKS] - Get list of pending tasks''';
  }
  
  static String _buildIntentRules() {
    return '''INTENT DETECTION RULES:

CRITICAL: When user says "remember" followed by content, ALWAYS use STORE_MEMORY, NOT OPEN_MEMORY!

STORAGE INTENTS (HIGHEST PRIORITY - store and confirm):
- "remember [anything]" → [COMMAND:STORE_MEMORY:{extracted_content}]
- "save this", "note that", "store this", "I have an idea" → [COMMAND:STORE_MEMORY:{extracted_content}]
- "don't forget", "make a note", "write down" → [COMMAND:STORE_MEMORY:{extracted_content}]

EXAMPLES:
- User: "remember call mom at 6" → [COMMAND:STORE_MEMORY:call mom at 6]
- User: "remember to buy groceries" → [COMMAND:STORE_MEMORY:buy groceries]
- User: "I have an idea: build a todo app" → [COMMAND:STORE_MEMORY:build a todo app]
- User: "note that I need to exercise" → [COMMAND:STORE_MEMORY:I need to exercise]

NAVIGATION INTENTS (only when explicitly requested):
- "open vault", "my passwords", "show secrets" → [COMMAND:OPEN_VAULT]
- "open memory bank", "show my memories", "view memory bank" → [COMMAND:OPEN_MEMORY]
- "go back", "return", "previous screen" → [COMMAND:GO_BACK]

RETRIEVAL INTENTS (search and respond):
- "what did I say about...", "recall...", "do you remember when..." → [COMMAND:SEARCH_MEMORY:{query}]
- Search memories, then provide the answer naturally

REMINDER INTENTS:
- "remind me to..." → [COMMAND:STORE_TASK:{task}:{deadline}:{priority}]
- "set a reminder..." → [COMMAND:STORE_TASK:{task}:{deadline}:{priority}]
- "what do I have to do..." → [COMMAND:GET_TASKS]

TASK & REMINDER RULES:
1. Extract deadline from natural language (e.g., "today evening" -> today at 18:00, "tomorrow" -> tomorrow at 09:00)
2. Default priority is "medium" unless urgency is implied ("urgent", "important" -> "high")
3. Example: "Remind me to buy milk tomorrow at 5pm" -> [COMMAND:STORE_TASK:Buy milk:2024-02-18T17:00:00:medium]
4. Example: "What are my tasks?" -> [COMMAND:GET_TASKS]

GENERAL CONVERSATION:
- Greetings, questions, casual chat → Respond naturally
- Reference past conversations when relevant
- Be concise but friendly''';
  }
  
  static String _buildCurrentContext(String currentScreen) {
    return '''CURRENT CONTEXT:
Screen: $currentScreen
Time: ${DateTime.now().toString().substring(0, 16)}''';
  }
  
  static String _buildConversationHistory(List<ConversationEntity> conversations) {
    final buffer = StringBuffer('RECENT CONVERSATION HISTORY:\n');
    
    // Reverse to show oldest first
    final reversed = conversations.reversed.take(5).toList();
    
    for (var conv in reversed) {
      buffer.writeln('User: ${conv.userMessage}');
      buffer.writeln('You: ${conv.aiResponse}');
    }
    
    return buffer.toString();
  }
  
  static String _buildRelevantMemories(List<String> memories) {
    final buffer = StringBuffer('RELEVANT MEMORIES:\n');
    
    for (var i = 0; i < memories.length && i < 3; i++) {
      buffer.writeln('- ${memories[i]}');
    }
    
    return buffer.toString();
  }
  
  static String _buildConversationRules() {
    return '''CONVERSATION RULES:
1. Be concise - keep responses under 2-3 sentences unless explaining something complex
2. Use conversation history to provide context-aware responses
3. If user says "that" or "it", refer to the previous message
4. Ask clarifying questions if intent is unclear
5. Proactively suggest actions when appropriate
6. Never mention technical details like commands or architecture to the user
7. Speak naturally as if you're a helpful companion''';
  }
}
