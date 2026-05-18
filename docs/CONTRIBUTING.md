# Contributing to UBI AI

Thank you for your interest in contributing! UBI is an open-source Personal AI Operating System and we welcome all contributions.

---

## Getting Started

1. **Fork** the repository
2. **Clone** your fork:
   ```bash
   git clone https://github.com/YOUR_USERNAME/Ubi-ai.git
   cd Ubi-ai
   ```
3. **Set up** your environment (see [API_KEYS_SETUP.md](API_KEYS_SETUP.md))
4. **Create a branch**:
   ```bash
   git checkout -b feature/your-feature-name
   ```

---

## Development Guidelines

### Code Style
- Follow [Dart effective style guide](https://dart.dev/guides/language/effective-dart/style)
- Use `flutter analyze` before submitting — zero warnings
- All new providers must use Riverpod code generation (`@riverpod`)
- No direct `setState` inside `NavigationDelegate` callbacks — always use `Future.microtask`

### Architecture Rules
- **No business logic in widgets** — use providers/notifiers
- **No direct Supabase calls from UI** — go through the service layer
- **Intent changes** must update both `IntentRouter` system prompt AND `ActionExecutor` handler
- New browser features should use the `activeBrowser*` global callback pattern

### Commit Messages
Follow [Conventional Commits](https://www.conventionalcommits.org/):
```
feat: add memory graph visualization
fix: prevent orb from going off-screen on landscape
refactor: split action_executor into smaller handlers
docs: add MEMORY_SYSTEM.md
```

---

## Priority Areas for Contribution

| Area | Complexity | Impact |
|---|---|---|
| Long-term memory graph | High | ⭐⭐⭐⭐⭐ |
| Voice interruption handling | Medium | ⭐⭐⭐⭐ |
| AI action pipeline chaining | High | ⭐⭐⭐⭐⭐ |
| iOS speech recognition support | Medium | ⭐⭐⭐⭐ |
| Streaming Groq responses | Medium | ⭐⭐⭐⭐ |
| Memory compression/pruning | Low | ⭐⭐⭐ |
| Better error fallback UI | Low | ⭐⭐⭐ |
| Unit tests for ActionExecutor | Low | ⭐⭐⭐⭐ |

---

## Pull Request Process

1. Ensure `flutter analyze` passes
2. Test on a real Android device (not just emulator — voice requires real mic)
3. Add a description of what changed and why
4. Reference any related issue: `Closes #42`
5. A maintainer will review within 48 hours

---

## Questions?

Open a [GitHub Discussion](https://github.com/Dhanushkotichukka/Ubi-ai/discussions) or tag `@Dhanushkotichukka` in an issue.
