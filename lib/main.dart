import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Import Supabase
import 'core/theme/app_theme.dart';
import 'core/constants/constants.dart';
import 'features/auth/presentation/screens/auth_screen.dart';
import 'features/assistant/presentation/widgets/assistant_overlay.dart';
import 'features/tasks/presentation/providers/task_providers.dart'; // Import task providers
// import 'features/settings/presentation/providers/settings_provider.dart'; // Removed invalid import
import 'features/assistant/presentation/providers/assistant_provider.dart';
import 'features/chat/presentation/pages/chat_history_page.dart';
import 'features/memory/presentation/pages/memories_page.dart';
import 'features/vault/presentation/screens/vault_screen.dart';
import 'features/webview/presentation/pages/smart_browser_page.dart';

import 'core/globals.dart';
import 'core/services/session_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  
  // Initialize Supabase
  final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  
  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    debugPrint('⚠️ WARNING: SUPABASE_URL or SUPABASE_ANON_KEY is missing in .env');
    debugPrint('⚠️ Supabase features (Memory) will not work correctly.');
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseKey,
  );
  
  runApp(const ProviderScope(child: UbiApp()));
}

class UbiApp extends ConsumerWidget {
  const UbiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialize background services
    // This ensures reminders are checked as long as the app is running
    // ignore: unused_local_variable
    final reminderChecker = ref.watch(reminderCheckerProvider);
    
    // Init Assistant
    ref.read(assistantNotifierProvider.notifier);
    
    // Init Session (New)
    ref.read(sessionManagerProvider).initSession();
    
    return MaterialApp(
      navigatorKey: navigatorKey, // KEY ADDED HERE
      title: AppConstants.appName,
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null) child,
            const AssistantOverlay(),
          ],
        );
      },
      routes: {
        '/memories': (context) => const MemoriesPage(),
        '/chat': (context) => const ChatHistoryPage(),
        '/vault': (context) => const VaultScreen(),
        '/browser': (context) => const SmartBrowserPage(),
      },
      home: const AuthScreen(),
    );
  }
}
