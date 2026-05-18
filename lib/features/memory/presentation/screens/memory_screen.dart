import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/constants.dart';
import '../providers/memory_provider.dart';
import 'package:intl/intl.dart';

class MemoryScreen extends ConsumerWidget {
  const MemoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memoryState = ref.watch(memoryNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Memory Bank"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(memoryNotifierProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: memoryState.when(
        data: (memories) {
          if (memories.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   const Icon(Icons.psychology_alt, size: 64, color: Colors.grey),
                   const SizedBox(height: 16),
                   Text(
                     "No memories found yet.",
                     style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey),
                   ),
                   const SizedBox(height: 8),
                   const Text("Ask Ubi to remember something!"),
                ],
              ),
            );
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: memories.length,
            itemBuilder: (context, index) {
              final memory = memories[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            memory.type == 'fact' ? Icons.lightbulb_outline : Icons.note,
                            size: 16, 
                            color: Theme.of(context).colorScheme.primary
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat.yMMMd().add_jm().format(memory.timestamp),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                          ),
                          const Spacer(),
                          if (memory.isSecure) const Icon(Icons.lock, size: 14, color: Colors.orange),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        memory.content,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading memories: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(memoryNotifierProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
