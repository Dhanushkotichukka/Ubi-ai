import 'package:equatable/equatable.dart';

class Reminder extends Equatable {
  final String id;
  final String taskId;
  final String userId;
  final String reminderText;
  final DateTime scheduledTime;
  final DateTime? deliveredAt;
  final String status; // 'pending', 'delivered', 'dismissed'
  final DateTime createdAt;

  const Reminder({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.reminderText,
    required this.scheduledTime,
    this.deliveredAt,
    this.status = 'pending',
    required this.createdAt,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'],
      taskId: json['task_id'],
      userId: json['user_id'] ?? '',
      reminderText: json['reminder_text'],
      scheduledTime: DateTime.parse(json['scheduled_time']),
      deliveredAt: json['delivered_at'] != null ? DateTime.parse(json['delivered_at']) : null,
      status: json['status'] ?? 'pending',
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'task_id': taskId,
      'user_id': userId,
      'reminder_text': reminderText,
      'scheduled_time': scheduledTime.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        taskId,
        userId,
        reminderText,
        scheduledTime,
        deliveredAt,
        status,
        createdAt,
      ];
}
