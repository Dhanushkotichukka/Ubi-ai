# API Keys Setup Guide

## Required Services

| Service | Purpose | Free Tier |
|---|---|---|
| [Groq](https://console.groq.com) | LLM for intent routing + chat responses | ✅ Yes (generous) |
| [Supabase](https://supabase.com) | Memory storage + authentication | ✅ Yes (500MB) |

---

## Step 1 — Get Your Groq API Key

1. Go to [console.groq.com](https://console.groq.com)
2. Sign up / log in
3. Navigate to **API Keys** → **Create API Key**
4. Copy the key (starts with `gsk_...`)

> UBI uses **LLaMA 3.3 70B** by default. The free tier gives ~14,400 requests/day.

---

## Step 2 — Set Up Supabase

1. Go to [supabase.com](https://supabase.com) → **New Project**
2. Save your **Project URL** and **Anon Key** (from Settings → API)
3. Run this SQL in the **SQL Editor**:

```sql
-- Create memories table
CREATE TABLE memories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id TEXT,
  content TEXT NOT NULL,
  type TEXT DEFAULT 'general',
  is_secure BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Create conversations table (rolling memory)
CREATE TABLE conversations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  session_id TEXT,
  user_message TEXT NOT NULL,
  ai_response TEXT NOT NULL,
  detected_intent TEXT,
  module TEXT DEFAULT 'voice',
  timestamp TIMESTAMP DEFAULT NOW()
);

-- Enable Row Level Security (optional but recommended)
ALTER TABLE memories ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
```

---

## Step 3 — Create Your `.env` File

In the project root, copy the example:

```bash
cp .env.example .env
```

Fill in your values:

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
GROQ_API_KEY=gsk_your_primary_key_here
GROQ_API_KEY_2=gsk_your_backup_key_here
```

> ⚠️ **NEVER commit `.env` to git.** It is already in `.gitignore`.

---

## Step 4 — Run the App

```bash
flutter pub get
flutter run
```

---

## Troubleshooting

| Error | Fix |
|---|---|
| `SUPABASE_URL is null` | Check `.env` file exists in project root |
| `401 Unauthorized` from Groq | Regenerate your API key |
| `Speech recognition not available` | Ensure microphone permission is granted on device |
| `WebView not loading` | Add `<uses-permission android:name="android.permission.INTERNET"/>` to AndroidManifest.xml |
