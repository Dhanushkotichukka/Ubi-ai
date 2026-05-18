# UBI AI — Architecture Overview

## System Architecture

UBI follows a **layered feature-first architecture** (Clean Architecture principles with Riverpod):

```
Presentation Layer   →  Widgets, Screens, Providers (Riverpod)
Domain Layer         →  Entities, Repository Interfaces, Use Cases
Data Layer           →  Implementations, Remote/Local DataSources, Models
Core Services        →  AI, Voice, Browser, Memory (cross-cutting)
```

---

## Voice Pipeline

```
Microphone Input
       ↓
 VoiceService (flutter_speech)
       ↓
 Stage 1: PASSIVE — Continuous listening for "Hey Ubi" wake word
       ↓  (wake word detected)
 Stage 2: ACTIVE — Full command capture (5s window)
       ↓  (command captured)
 IntentRouter.route(text, context)  ← Groq LLaMA3 JSON classifier
       ↓
 ActionExecutor.execute(intent)
       ↓
 Stage 3: TTS Response → flutter_tts speaks
       ↓
 Stage 1: PASSIVE (loop)
```

---

## Intent Router

The IntentRouter sends user speech + screen context to Groq and receives strict JSON:

```json
{
  "intent": "NAVIGATION | CONTROL | REMEMBER | RECALL | ADD_TASK | CHAT",
  "params": { ... },
  "response": "Only for CHAT intent"
}
```

**Context injection:** Before routing, the system injects:
- Current screen (native app vs browser URL)
- Live page content (top 20 titles/links visible on screen)
- Current date/time

---

## Action Executor

```
IntentType.navigation  → SmartBrowser._navigate(url)
IntentType.control     → activeBrowserClick(target) or activeBrowserScroll(direction)
IntentType.remember    → SupabaseMemoryService.storeMemory(content, isSecure)
IntentType.recall      → MemoryService.searchMemories(query) + Groq natural language summary
IntentType.addTask     → NotificationService.scheduleReminder(title, time)
IntentType.chat        → GroqService.generateCompletion(prompt, systemPrompt)
                         ↳ Injects: memory context + last 3 conversation turns
```

---

## Memory System

```
User speaks → "Remember my bank PIN is 1234"
                    ↓
         SupabaseMemoryService.storeMemory()
                    ↓
         Stored in Supabase memories table
         (with optional embedding vector for semantic search)

User speaks → "What is my bank PIN?"
                    ↓
         MemoryService.searchMemories("bank PIN")
                    ↓
         Returns top-k semantic matches
                    ↓
         Groq generates natural language response:
         "Your bank PIN is 1234. Keep it safe."
```

---

## Smart Browser

```
SmartBrowserPage
├── _tabs: List<_BrowserTab>    ← each tab has its own WebViewController
├── _activeTabIndex: int
│
├── Global Callbacks (cross-feature access)
│   ├── activeBrowserNavigate(url)
│   ├── activeBrowserClick(target)   ← unified: ordinal OR text match
│   ├── activeBrowserScroll(dir)
│   └── activeBrowserGetContent()    ← reads live DOM for AI context
│
├── JS Click Engine
│   ├── Ordinal: "first/second/third" → querySelector YouTube links by index
│   └── Text Match: find element → walk up DOM to <a> or <button> parent
│
└── NavigationDelegate (all state updates via Future.microtask)
    ├── onPageStarted → tab.isLoading = true
    ├── onPageFinished → tab.title, tab.canGoBack/Forward, tab.isLoading = false
    └── onWebResourceError → only main frame errors handled
```

---

## State Management

All state uses **Riverpod** with code generation:

| Provider | Type | Purpose |
|---|---|---|
| `assistantNotifierProvider` | StateNotifier | Orb state, voice stage, messages |
| `browserUrlProvider` | StateProvider | Active tab URL (synced from SmartBrowser) |
| `browserLoadingProvider` | StateProvider | Loading indicator |
| `memoryNotifierProvider` | StateNotifier | Memory list |
| `conversationRepositoryProvider` | FutureProvider | Rolling context store |
| `voiceDataSourceProvider` | Provider | VoiceService singleton |

---

## File Structure

```
lib/
├── core/
│   ├── constants/ubi_colors.dart         # Design system colors
│   ├── services/
│   │   ├── intent_router.dart            # Groq JSON classifier
│   │   ├── action_executor.dart          # Intent → action dispatcher
│   │   ├── groq_service.dart             # Groq API client
│   │   ├── supabase_memory_service.dart  # Memory CRUD + search
│   │   └── notification_service.dart     # Local notifications
│   └── globals.dart                      # navigatorKey, browser callbacks
│
├── features/
│   ├── assistant/
│   │   ├── domain/entities/assistant_status.dart
│   │   └── presentation/
│   │       ├── providers/assistant_provider.dart   # Voice state machine
│   │       └── widgets/assistant_overlay.dart      # Arc Reactor orb
│   ├── voice/
│   │   └── data/datasources/voice_service.dart     # Speech recognizer
│   ├── webview/
│   │   └── presentation/pages/smart_browser_page.dart
│   ├── memory/
│   ├── vault/
│   ├── home/
│   └── auth/
└── shared/widgets/ubi_glass_card.dart
```
