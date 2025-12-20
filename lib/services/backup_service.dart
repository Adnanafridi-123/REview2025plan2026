import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/goal.dart';
import '../models/habit.dart';
import '../utils/constants.dart';
import 'storage_service.dart';

/// Backup and Export Service for Reflect Plan
/// Handles data backup, export, and import functionality
class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  /// Export all user data to a JSON file
  Future<String?> exportToJson() async {
    try {
      final data = _collectAllData();
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);
      
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'reflect_plan_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      
      await file.writeAsString(jsonString);
      
      if (kDebugMode) {
        debugPrint('✅ Backup created: ${file.path}');
      }
      
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Export failed: $e');
      }
      return null;
    }
  }

  /// Share backup file
  Future<bool> shareBackup() async {
    try {
      final filePath = await exportToJson();
      if (filePath == null) return false;
      
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Reflect Plan Backup',
        text: 'My Reflect Plan data backup from ${DateTime.now().toString().split(' ')[0]}',
      );
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Share failed: $e');
      }
      return false;
    }
  }

  /// Import data from JSON file
  Future<ImportResult> importFromJson(String jsonString) async {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      
      // Validate backup format
      if (!data.containsKey('version') || !data.containsKey('exportDate')) {
        return ImportResult(
          success: false,
          message: 'Invalid backup file format',
        );
      }
      
      int goalsImported = 0;
      int habitsImported = 0;
      
      // Import goals
      if (data.containsKey('goals')) {
        final goalsList = data['goals'] as List;
        for (final goalData in goalsList) {
          try {
            final goal = _goalFromJson(goalData as Map<String, dynamic>);
            await StorageService.addGoal(goal);
            goalsImported++;
          } catch (e) {
            if (kDebugMode) {
              debugPrint('Failed to import goal: $e');
            }
          }
        }
      }
      
      // Import habits
      if (data.containsKey('habits')) {
        final habitsList = data['habits'] as List;
        for (final habitData in habitsList) {
          try {
            final habit = _habitFromJson(habitData as Map<String, dynamic>);
            await StorageService.addHabit(habit);
            habitsImported++;
          } catch (e) {
            if (kDebugMode) {
              debugPrint('Failed to import habit: $e');
            }
          }
        }
      }
      
      return ImportResult(
        success: true,
        message: 'Imported $goalsImported goals and $habitsImported habits',
        goalsImported: goalsImported,
        habitsImported: habitsImported,
      );
    } catch (e) {
      return ImportResult(
        success: false,
        message: 'Import failed: $e',
      );
    }
  }

  /// Collect all data for backup
  Map<String, dynamic> _collectAllData() {
    final goals = StorageService.getAllGoals();
    final habits = StorageService.getAllHabits();
    final progress = StorageService.getUserProgress();
    
    return {
      'version': AppConstants.appVersion,
      'exportDate': DateTime.now().toIso8601String(),
      'appName': AppConstants.appName,
      'reviewYear': AppConstants.reviewYear,
      'planYear': AppConstants.planYear,
      'goals': goals.map((g) => _goalToJson(g)).toList(),
      'habits': habits.map((h) => _habitToJson(h)).toList(),
      'progress': {
        'totalPoints': progress.totalPoints,
        'level': progress.level,
        'earnedBadgeIds': progress.earnedBadgeIds,
      },
      'statistics': {
        'totalGoals': goals.length,
        'completedGoals': goals.where((g) => g.isCompleted).length,
        'totalHabits': habits.length,
        'bestStreak': habits.isEmpty ? 0 : habits.map((h) => h.bestStreak).reduce((a, b) => a > b ? a : b),
      },
    };
  }

  /// Convert Goal to JSON
  Map<String, dynamic> _goalToJson(Goal goal) {
    return {
      'id': goal.id,
      'name': goal.name,
      'category': goal.category,
      'description': goal.description,
      'targetValue': goal.targetValue,
      'currentValue': goal.currentValue,
      'deadline': goal.deadline.toIso8601String(),
      'priority': goal.priority,
      'notes': goal.notes,
      'isCompleted': goal.isCompleted,
      'createdAt': goal.createdAt.toIso8601String(),
      'completedAt': goal.completedAt?.toIso8601String(),
      'reminderTime': goal.reminderTime,
      'reminderEnabled': goal.reminderEnabled,
      'milestones': goal.milestones.map((m) => {
          'id': m.id,
          'title': m.title,
          'isCompleted': m.isCompleted,
          'completedAt': m.completedAt?.toIso8601String(),
          'dueDate': m.dueDate?.toIso8601String(),
          'description': m.description,
        }).toList(),
    };
  }

  /// Convert Habit to JSON
  Map<String, dynamic> _habitToJson(Habit habit) {
    return {
      'id': habit.id,
      'name': habit.name,
      'frequency': habit.frequency,
      'category': habit.category,
      'currentStreak': habit.currentStreak,
      'bestStreak': habit.bestStreak,
      'reminderTime': habit.reminderTime,
      'createdAt': habit.createdAt.toIso8601String(),
      'isActive': habit.isActive,
      'completionDates': habit.completionDates.map((d) => d.toIso8601String()).toList(),
    };
  }

  /// Convert JSON to Goal
  Goal _goalFromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      description: json['description'] as String? ?? '',
      targetValue: (json['targetValue'] as num).toDouble(),
      currentValue: (json['currentValue'] as num).toDouble(),
      deadline: DateTime.parse(json['deadline'] as String),
      priority: json['priority'] as String? ?? 'Medium',
      notes: json['notes'] as String? ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt'] as String) 
          : null,
      reminderTime: json['reminderTime'] as String?,
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      milestones: (json['milestones'] as List?)?.map((m) {
        final map = m as Map<String, dynamic>;
        return Milestone(
          id: map['id'] as String,
          title: map['title'] as String,
          isCompleted: map['isCompleted'] as bool? ?? false,
          completedAt: map['completedAt'] != null 
              ? DateTime.parse(map['completedAt'] as String) 
              : null,
          dueDate: map['dueDate'] != null 
              ? DateTime.parse(map['dueDate'] as String) 
              : null,
          description: map['description'] as String?,
        );
      }).toList(),
    );
  }

  /// Convert JSON to Habit
  Habit _habitFromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      name: json['name'] as String,
      frequency: json['frequency'] as String? ?? 'Daily',
      category: json['category'] as String? ?? 'Personal',
      currentStreak: json['currentStreak'] as int? ?? 0,
      bestStreak: json['bestStreak'] as int? ?? 0,
      reminderTime: json['reminderTime'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isActive: json['isActive'] as bool? ?? true,
      completionDates: (json['completionDates'] as List?)
          ?.map((d) => DateTime.parse(d as String))
          .toList(),
    );
  }

  /// Get backup file size
  Future<String> getBackupSize() async {
    try {
      final data = _collectAllData();
      final jsonString = jsonEncode(data);
      final bytes = utf8.encode(jsonString).length;
      
      if (bytes < 1024) {
        return '$bytes B';
      } else if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(1)} KB';
      } else {
        return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Delete old backups (keep only last N)
  Future<int> cleanOldBackups({int keepCount = 5}) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final files = directory
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('reflect_plan_backup_'))
          .toList();
      
      if (files.length <= keepCount) return 0;
      
      // Sort by modification time (oldest first)
      files.sort((a, b) => a.statSync().modified.compareTo(b.statSync().modified));
      
      int deleted = 0;
      for (var i = 0; i < files.length - keepCount; i++) {
        await files[i].delete();
        deleted++;
      }
      
      return deleted;
    } catch (e) {
      return 0;
    }
  }
}

/// Result of import operation
class ImportResult {
  final bool success;
  final String message;
  final int goalsImported;
  final int habitsImported;

  ImportResult({
    required this.success,
    required this.message,
    this.goalsImported = 0,
    this.habitsImported = 0,
  });
}
