<div align="center">

# 🤖 UBI AI — Personal AI Operating System

**A voice-first, Jarvis-class AI assistant built with Flutter**  
*Browser Control · Memory Vault · Multi-Tab Navigation · Rolling Context · Groq LLM*

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart)](https://dart.dev)
[![Groq](https://img.shields.io/badge/AI-Groq_LLaMA3-FF6B35)](https://groq.com)
[![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase)](https://supabase.com)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

</div>

---

## 🎯 What Is UBI?

UBI is not a chatbot. It is a **Personal AI Operating System** — a voice-first, always-on assistant that:

- **Controls your browser** by speaking: *"Open YouTube, search Flutter tutorials, click the first video"*
- **Remembers your life** via a secure encrypted memory vault
- **Understands context** through rolling 3-turn conversation memory
- **Browses autonomously** with real DOM interaction via injected JavaScript
- **Recognizes you** using your stored identity, preferences, and habits
- **Thinks like Jarvis** — calm, concise, proactive, and never robotic

---

## ✨ Features

### 🎙️ Voice Intelligence
| Feature | Description |
|---|---|
| Wake Word Detection | Passive stage listens for "Hey Ubi" continuously |
| Intent Classification | Groq-powered NLP routes: NAVIGATE / REMEMBER / RECALL / CONTROL / CHAT / ADD_TASK |
| Rolling Memory | Last 3 conversation turns injected into every AI response |
| Screen-Aware AI | Reads live page content and injects it into LLM context |
| Natural Recall | Stored memories returned as natural language, not raw dumps |

### 🌐 Smart Browser Agent
| Feature | Description |
|---|---|
| Multi-Tab System | Chrome-style tab bar with add/close/switch (each tab has its own WebViewController) |
| Ordinal Clicking | "Play the first video" → finds 1st `<a href="*watch*">` element and clicks it |
| Text Matching | "Click on Pedi" → finds element, walks up DOM to nearest `<a>`/`<button>` parent |
| Context-Aware Search | If on YouTube → searches YouTube; if on GitHub → searches GitHub |
| AI Summarize | Extract and summarize any page with one voice command |

### 🧠 Memory System
| Feature | Description |
|---|---|
| Supabase Vault | Cloud-synced encrypted memory storage |
| Semantic Search | Vector-based memory retrieval for relevant context injection |
| Secure Entries | Sensitive memories masked unless PIN verified |
| Local Caching | Isar database for offline-first performance |

### 🎨 Premium UI
| Feature | Description |
|---|---|
| Arc Reactor Orb | Multi-layer animated floating assistant orb |
| Sound Wave Visualizer | Sine-wave bars animate during listening |
| Glassmorphic Bubbles | State-labeled speech bubbles with backdrop blur |
| Time-Aware Home | Dynamic greeting (Morning/Afternoon/Evening) + animated module cards |
| Edge-Snap Dragging | Orb snaps to left/right edge with spring physics |

---

## 🏗️ Architecture

```
UBI AI Architecture
├── Voice Pipeline
│   ├── Stage 1: Passive Listener (wake word detection)
│   ├── Stage 2: Active Listener (command capture)
│   └── Stage 3: TTS Response (speak + return to passive)
│
├── AI Processing Pipeline
│   ├── IntentRouter   → Groq LLM classifies intent to structured JSON
│   ├── ActionExecutor → Executes based on intent type
│   │   ├── NAVIGATION → SmartBrowser navigate
│   │   ├── CONTROL    → JS injection (click/scroll)
│   │   ├── REMEMBER   → Supabase memory store
│   │   ├── RECALL     → Semantic search + natural language answer
│   │   ├── ADD_TASK   → Local notification scheduler
│   │   └── CHAT       → Groq LLM with rolling memory context
│   └── ResponseSpeaker → TTS output
│
├── Memory System
│   ├── SupabaseMemoryService (cloud sync + vector search)
│   ├── IsarDatabase (local cache + offline)
│   └── ConversationRepository (rolling context store)
│
├── Smart Browser
│   ├── Multi-tab WebViewController pool
│   ├── NavigationDelegate (microtask-safe Riverpod updates)
│   ├── JS Engine (ordinal/text click, scroll, page extraction)
│   └── activeBrowserGetContent (live DOM snapshot for AI context)
│
└── State Management
    └── Riverpod (AssistantNotifier, BrowserProviders, MemoryNotifier)
```

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter 3.x + Dart 3.x |
| **State Management** | Riverpod (code-gen) |
| **AI / LLM** | Groq API (LLaMA 3.3-70B) |
| **Backend** | Supabase (PostgreSQL + pgvector) |
| **Local DB** | Isar (embedded NoSQL) |
| **Voice** | flutter_speech (Android SpeechRecognizer) |
| **TTS** | flutter_tts |
| **Browser** | webview_flutter (WebViewController + JS injection) |
| **Fonts** | Google Fonts (Outfit) |
| **Animations** | flutter_animate |
| **Notifications** | flutter_local_notifications |

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.x+
- Android device/emulator (API 24+)
- Groq API key → [console.groq.com](https://console.groq.com)
- Supabase project → [supabase.com](https://supabase.com)

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/Dhanushkotichukka/Ubi-ai.git
cd Ubi-ai

# 2. Install dependencies
flutter pub get

# 3. Configure environment (see below)
cp .env.example .env

# 4. Run on Android
flutter run
```

### Environment Setup

Create `.env` in the project root:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your_supabase_anon_key
GROQ_API_KEY=your_groq_api_key
GROQ_API_KEY_2=your_secondary_groq_key  # optional: for fallback
```

> See [API_KEYS_SETUP.md](docs/API_KEYS_SETUP.md) for detailed instructions.

### Supabase Setup

Run this SQL in your Supabase SQL editor to create the memories table:

```sql
CREATE TABLE memories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users,
  content TEXT NOT NULL,
  type TEXT DEFAULT 'general',
  is_secure BOOLEAN DEFAULT false,
  embedding VECTOR(1536),
  created_at TIMESTAMP DEFAULT NOW()
);

-- Enable vector similarity search
CREATE INDEX ON memories USING ivfflat (embedding vector_cosine_ops);
```

---

## 🗺️ Roadmap

### ✅ Completed (v4.0)
- [x] Multi-tab Smart Browser with tab bar UI
- [x] Ordinal + text-based DOM clicking via JS injection
- [x] Rolling 3-turn conversation memory
- [x] Natural language memory recall (no raw dumps)
- [x] Screen-aware AI (live page content in context)
- [x] Arc Reactor floating orb with sound wave visualizer
- [x] Premium Home Screen with animated module grid
- [x] Riverpod build-phase error elimination

### 🔜 v5.0 (Planned)
- [ ] **Long-Term Memory Graph** — connect people, goals, habits into relationship maps
- [ ] **Daily Intelligence Layer** — proactive reminders, pattern detection, routine suggestions
- [ ] **AI Action Pipelines** — "Research Flutter internships and save top 5" (multi-step chains)
- [ ] **Voice Interruption** — interrupt UBI mid-sentence with a new command
- [ ] **Autonomous Browser Agent** — book tickets, fill forms, compare products

### 🔮 v6.0 (Vision)
- [ ] **Agent Framework** — Intent Analyzer → Planner → Tool Selector → Memory Retriever → Executor → Reflection
- [ ] **Streaming Responses** — real-time token streaming from Groq
- [ ] **Isolate Workers** — offload AI processing to background isolates
- [ ] **Memory Compression** — intelligent summarization of old memory entries
- [ ] **Cross-Device Sync** — seamless sync across Android, iOS, and Desktop

---

## 📁 Project Structure

```
lib/
├── core/
│   ├── constants/         # UbiColors, app constants
│   ├── services/          # IntentRouter, ActionExecutor, GroqService, MemoryService
│   ├── globals.dart       # Navigation key, global browser callbacks
│   └── errors/            # Failure types
├── features/
│   ├── assistant/         # AssistantOverlay (Arc Reactor orb), AssistantNotifier
│   ├── ai_processing/     # ConversationRepository, AI datasources
│   ├── auth/              # Supabase auth
│   ├── chat/              # Chat history page
│   ├── home/              # HomeScreen (premium animated grid)
│   ├── memory/            # Memory vault pages, Isar + Supabase sync
│   ├── tasks/             # Reminder scheduler, notification service
│   ├── vault/             # Encrypted secret store
│   ├── voice/             # VoiceService (passive + active stage pipeline)
│   └── webview/           # SmartBrowserPage (multi-tab, JS engine)
└── shared/
    └── widgets/           # UbiGlassCard, shared components
```

---

## 🤝 Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](docs/CONTRIBUTING.md) first.

```bash
# Create a feature branch
git checkout -b feature/your-feature-name

# Make changes, then commit
git commit -m "feat: description of your change"

# Push and open a PR
git push origin feature/your-feature-name
```

---

## 📜 License

MIT License — see [LICENSE](LICENSE) for details.

---

<div align="center">

**Built with ❤️ by [Dhanushkoti Chukka](https://github.com/Dhanushkotichukka)**

*UBI is not just an app. It's a new layer between you and the digital world.*

</div>
