import 'package:equatable/equatable.dart';

class Task extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final DateTime? deadline;
  final String priority; // 'low', 'medium', 'high'
  final String status; // 'pending', 'completed', 'cancelled'
  final DateTime? reminderTime;
  final DateTime? lastRemindedAt;
  final DateTime createdAt;
  final DateTime? completedAt;
  final Map<String, dynamic>? metadata;

  const Task({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.deadline,
    this.priority = 'medium',
    this.status = 'pending',
    this.reminderTime,
    this.lastRemindedAt,
    required this.createdAt,
    this.completedAt,
    this.metadata,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      userId: json['user_id'] ?? '',
      title: json['title'],
      description: json['description'],
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
      priority: json['priority'] ?? 'medium',
      status: json['status'] ?? 'pending',
      reminderTime: json['reminder_time'] != null ? DateTime.parse(json['reminder_time']) : null,
      lastRemindedAt: json['last_reminded_at'] != null ? DateTime.parse(json['last_reminded_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at']) : null,
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'deadline': deadline?.toIso8601String(),
      'priority': priority,
      'status': status,
      'reminder_time': reminderTime?.toIso8601String(),
      'last_reminded_at': lastRemindedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'metadata': metadata,
    };
  }

  Task copyWith({
    String? title,
    String? description,
    DateTime? deadline,
    String? priority,
    String? status,
    DateTime? reminderTime,
    DateTime? lastRemindedAt,
    DateTime? completedAt,
    Map<String, dynamic>? metadata,
  }) {
    return Task(
      id: id,
      userId: userId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      reminderTime: reminderTime ?? this.reminderTime,
      lastRemindedAt: lastRemindedAt ?? this.lastRemindedAt,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        description,
        deadline,
        priority,
        status,
        reminderTime,
        lastRemindedAt,
        createdAt,
        completedAt,
        metadata,
      ];
}
