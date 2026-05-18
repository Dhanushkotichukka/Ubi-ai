import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../features/vault/presentation/screens/vault_screen.dart';
import '../../features/memory/presentation/screens/memory_screen.dart';
import '../../features/memory/data/models/memory_entity.dart';
import '../../features/memory/presentation/providers/memory_provider.dart';
import '../../features/tasks/presentation/providers/task_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'service_providers.dart';
import '../../core/globals.dart'; // Import globals

part 'command_service.g.dart';

@riverpod
CommandService commandService(CommandServiceRef ref) => CommandService(ref);

class CommandService {
  final Ref ref;
  
  CommandService(this.ref);
  
  Future<String?> executeCommand(String command, BuildContext context) async {
    debugPrint("⚙️  COMMAND SERVICE: Received command: $command");
    
    if (command.contains("OPEN_VAULT")) {
      debugPrint("🔓 Opening Vault...");
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (context) => const VaultScreen()),
      );
      return null;
    } else if (command.contains("OPEN_MEMORY")) {
      debugPrint("🧠 Opening Memory Bank...");
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (context) => const MemoryScreen()),
      );
      return null;
    } else if (command.contains("GO_BACK")) {
      debugPrint("⬅️  Going back...");
      navigatorKey.currentState?.pop();
      return null;
    } else if (command.contains("STORE_MEMORY:")) {
      // Extract content after STORE_MEMORY:
      final content = command.split("STORE_MEMORY:")[1].trim();
      debugPrint("💾 STORING MEMORY: '$content'");
      await _storeMemory(content);
      return "I've saved that to your Memory Bank.";
    } else if (command.contains("SEARCH_MEMORY:")) {
      // Extract query after SEARCH_MEMORY:
      final query = command.split("SEARCH_MEMORY:")[1].trim();
      debugPrint("🔍 SEARCHING MEMORY: '$query'");
      final results = await _searchMemory(query);
      if (results.isEmpty) {
        return "I couldn't find anything about that in your memories.";
      } else {
        return "I found this: ${results.first.content}";
      }
    } else if (command.contains("STORE_TASK:")) {
      // Extract params: [COMMAND:STORE_TASK:{title}:{deadline}:{priority}]
      final params = command.split("STORE_TASK:")[1].trim();
      return await _storeTask(params);
    } else if (command.contains("GET_TASKS")) {
      return await _getTasks();
    }
    
    debugPrint("❓ Unknown command: $command");
    return null;
  }
  
  Future<String> _storeTask(String params) async {
    try {
      // Parse params (simple split by colon)
      // Expected format: title:deadline:priority
      // Handle case where title has colons
      final parts = params.split(":");
      
      String title = parts[0];
      String? deadlineStr;
      String priority = 'medium';
      
      if (parts.length >= 3) {
        // Assume last two are deadline and priority
        priority = parts.last;
        deadlineStr = parts[parts.length - 2];
        title = parts.sublist(0, parts.length - 2).join(":");
      } else if (parts.length == 2) {
        // Assume last is deadline
        deadlineStr = parts.last;
        title = parts.first;
      }
      
      DateTime? deadline;
      if (deadlineStr != null && deadlineStr != 'null') {
        deadline = DateTime.tryParse(deadlineStr);
      }
      
      debugPrint("📝 Storing task: '$title', due: $deadline, priority: $priority");
      
      final taskService = ref.read(taskServiceProvider);
      final reminderService = ref.read(reminderServiceProvider);
      
      final task = await taskService.storeTask(
        title: title,
        deadline: deadline,
        priority: priority,
      );
      
      if (task != null && deadline != null) {
        // Schedule reminder 1 hour before deadline
        final reminderTime = deadline.subtract(const Duration(hours: 1));
        if (reminderTime.isAfter(DateTime.now())) {
          await reminderService.scheduleReminder(
            taskId: task.id,
            reminderTime: reminderTime,
            reminderText: "You have a task due in 1 hour: $title",
          );
        }
      }
      
      return "I've added '$title' to your tasks.";
    } catch (e) {
      debugPrint("❌ Error storing task: $e");
      return "I had trouble saving that task.";
    }
  }
  
  Future<String> _getTasks() async {
    try {
      final taskService = ref.read(taskServiceProvider);
      final tasks = await taskService.getPendingTasks();
      
      if (tasks.isEmpty) {
        return "You have no pending tasks.";
      }
      
      // Format task list for speech
      final buffer = StringBuffer("Here are your tasks: ");
      for (var i = 0; i < tasks.length; i++) {
        final task = tasks[i];
        buffer.write("${i + 1}. ${task.title}");
        if (task.deadline != null) {
          // Format deadline nicely
           // Simple format for now
           buffer.write(" due ${task.deadline.toString().substring(0, 16)}");
        }
        buffer.write(". ");
      }
      
      return buffer.toString();
    } catch (e) {
      debugPrint("❌ Error getting tasks: $e");
      return "I couldn't retrieve your tasks.";
    }
  }
  
  Future<void> _storeMemory(String content) async {
    try {
      debugPrint("📝 Creating MemoryEntity for: '$content'");
      final memory = MemoryEntity()
        ..content = content
        ..timestamp = DateTime.now()
        ..type = 'idea'
        ..isSecure = false;
      
      debugPrint("🔌 Getting memory service...");
      // Get memory repository and store
      final memoryService = ref.read(supabaseMemoryServiceProvider);
      
      debugPrint("☁️ Saving to Supabase...");
      await memoryService.storeMemory(memory);
      
      debugPrint("✅ Successfully stored memory: $content");
    } catch (e, stackTrace) {
      debugPrint("❌ Error storing memory: $e");
      debugPrint("Stack trace: $stackTrace");
    }
  }
  
  Future<List<MemoryEntity>> _searchMemory(String query) async {
    try {
      final memoryService = ref.read(supabaseMemoryServiceProvider);
      final memories = await memoryService.searchMemories(query);
      
      debugPrint("✅ Found ${memories.length} memories");
      return memories;

    } catch (e) {
      debugPrint("❌ Error searching memory: $e");
      return [];
    }
  }
}
