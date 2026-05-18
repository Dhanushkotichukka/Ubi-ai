import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/supabase_memory_service.dart';
import '../../../../features/ai_processing/presentation/providers/conversation_provider.dart';

class ChatHistoryPage extends ConsumerWidget {
  const ChatHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // We need a provider that fetches *Sessions*, not just messages.
    // Assuming we added a method to get recent sessions or we reuse conversation repo.
    // For now, let's fetch ALL recent messages and group them manually or 
    // fetch sessions if we have that provider.
    
    // Using conversationRepositoryProvider to fetch recent conversations (messages) for now
    // Ideally we should use the `chat_sessions` table we created.
    final historyAsync = ref.watch(recentConversationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: historyAsync.when(
        data: (conversations) {
          if (conversations.isEmpty) return const Center(child: Text("No history yet."));

          // Group by Date for "Yesterday", "Today" logic
          final grouped = <String, List<dynamic>>{};
          for (var c in conversations) {
            final dateStr = DateFormat('yyyy-MM-dd').format(c.timestamp);
            if (!grouped.containsKey(dateStr)) grouped[dateStr] = [];
            grouped[dateStr]!.add(c);
          }

          final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a)); // Descending

          return ListView.builder(
            itemCount: sortedKeys.length,
            itemBuilder: (context, index) {
              final key = sortedKeys[index];
              final msgs = grouped[key]!;
              
              String header = key;
              final now = DateTime.now();
              final today = DateFormat('yyyy-MM-dd').format(now);
              final yesterday = DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 1)));
              
              if (key == today) header = "Today";
              else if (key == yesterday) header = "Yesterday";

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Padding(
                     padding: const EdgeInsets.all(8.0),
                     child: Text(header, style: Theme.of(context).textTheme.headlineSmall),
                   ),
                   ...msgs.map((msg) => ListTile(
                      title: Text(msg.userMessage, maxLines: 1),
                      subtitle: Text(msg.aiResponse, maxLines: 2, overflow: TextOverflow.ellipsis),
                      leading: Icon(Icons.chat_bubble_outline),
                      onTap: () {
                         // Show full detail
                         showDialog(context: context, builder: (ctx) => AlertDialog(
                           title: Text("Conversation"),
                           content: SingleChildScrollView(
                             child: Column(
                               crossAxisAlignment: CrossAxisAlignment.start,
                               children: [
                                 Text("You:", style: TextStyle(fontWeight: FontWeight.bold)),
                                 Text(msg.userMessage),
                                 SizedBox(height: 10),
                                 Text("AI:", style: TextStyle(fontWeight: FontWeight.bold)),
                                 Text(msg.aiResponse),
                               ],
                             ),
                           ),
                           actions: [TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text("Close"))],
                         ));
                      },
                   )).toList()
                ],
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text("Error: $e")),
      ),
    );
  }
}

// Simple provider wrapper for UI
final recentConversationsProvider = FutureProvider<List<dynamic>>((ref) async {
   final repo = await ref.read(conversationRepositoryProvider.future);
   final result = await repo.getRecentConversations(limit: 50);
   return result.getOrElse((l) => []);
});
