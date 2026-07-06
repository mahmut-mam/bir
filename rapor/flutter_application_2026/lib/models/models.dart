import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class AppUser {
  final String username;
  final String password;
  final String role;
  final bool canDelete;
  final bool canEdit;
  final bool canRead;
  final List<String> accessibleProjectNames;
  final bool isActive;

  // Granular permissions
  final bool summaryRead;
  final bool summaryAdd;
  final bool summaryEdit;
  final bool summaryDelete;

  final bool tasksRead;
  final bool tasksAdd;
  final bool tasksEdit;
  final bool tasksDelete;

  final bool financeRead;
  final bool financeAdd;
  final bool financeEdit;
  final bool financeDelete;

  final bool attachmentsRead;
  final bool attachmentsAdd;
  final bool attachmentsEdit;
  final bool attachmentsDelete;

  final bool archiveRead;
  final bool archiveAdd;
  final bool archiveEdit;
  final bool archiveDelete;

  AppUser({
    required this.username,
    required this.password,
    required this.role,
    required this.canDelete,
    required this.canEdit,
    required this.canRead,
    required this.accessibleProjectNames,
    this.isActive = true,
    this.summaryRead = true,
    this.summaryAdd = true,
    this.summaryEdit = true,
    this.summaryDelete = true,
    this.tasksRead = true,
    this.tasksAdd = true,
    this.tasksEdit = true,
    this.tasksDelete = true,
    this.financeRead = true,
    this.financeAdd = true,
    this.financeEdit = true,
    this.financeDelete = true,
    this.attachmentsRead = true,
    this.attachmentsAdd = true,
    this.attachmentsEdit = true,
    this.attachmentsDelete = true,
    this.archiveRead = true,
    this.archiveAdd = true,
    this.archiveEdit = true,
    this.archiveDelete = true,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'password': password,
        'role': role,
        'canDelete': canDelete,
        'canEdit': canEdit,
        'canRead': canRead,
        'accessibleProjectNames': accessibleProjectNames,
        'isActive': isActive,
        'summaryRead': summaryRead,
        'summaryAdd': summaryAdd,
        'summaryEdit': summaryEdit,
        'summaryDelete': summaryDelete,
        'tasksRead': tasksRead,
        'tasksAdd': tasksAdd,
        'tasksEdit': tasksEdit,
        'tasksDelete': tasksDelete,
        'financeRead': financeRead,
        'financeAdd': financeAdd,
        'financeEdit': financeEdit,
        'financeDelete': financeDelete,
        'attachmentsRead': attachmentsRead,
        'attachmentsAdd': attachmentsAdd,
        'attachmentsEdit': attachmentsEdit,
        'attachmentsDelete': attachmentsDelete,
        'archiveRead': archiveRead,
        'archiveAdd': archiveAdd,
        'archiveEdit': archiveEdit,
        'archiveDelete': archiveDelete,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final role = json['role'] ?? 'viewer';
    final isAdmin = role == 'admin';
    final isEditor = role == 'editor';

    final canReadDefault = json['canRead'] ?? true;
    final canEditDefault = json['canEdit'] ?? (isAdmin || isEditor);
    final canDeleteDefault = json['canDelete'] ?? isAdmin;

    return AppUser(
      username: json['username'] ?? '',
      password: json['password'] ?? '',
      role: role,
      canDelete: json['canDelete'] ?? false,
      canEdit: json['canEdit'] ?? false,
      canRead: json['canRead'] ?? true,
      accessibleProjectNames:
          List<String>.from(json['accessibleProjectNames'] ?? []),
      isActive: json['isActive'] ?? true,
      summaryRead: json['summaryRead'] ?? canReadDefault,
      summaryAdd: json['summaryAdd'] ?? canEditDefault,
      summaryEdit: json['summaryEdit'] ?? canEditDefault,
      summaryDelete: json['summaryDelete'] ?? canDeleteDefault,
      tasksRead: json['tasksRead'] ?? canReadDefault,
      tasksAdd: json['tasksAdd'] ?? canEditDefault,
      tasksEdit: json['tasksEdit'] ?? canEditDefault,
      tasksDelete: json['tasksDelete'] ?? canDeleteDefault,
      financeRead: json['financeRead'] ?? canReadDefault,
      financeAdd: json['financeAdd'] ?? canEditDefault,
      financeEdit: json['financeEdit'] ?? canEditDefault,
      financeDelete: json['financeDelete'] ?? canDeleteDefault,
      attachmentsRead: json['attachmentsRead'] ?? canReadDefault,
      attachmentsAdd: json['attachmentsAdd'] ?? canEditDefault,
      attachmentsEdit: json['attachmentsEdit'] ?? canEditDefault,
      attachmentsDelete: json['attachmentsDelete'] ?? canDeleteDefault,
      archiveRead: json['archiveRead'] ?? canReadDefault,
      archiveAdd: json['archiveAdd'] ?? canEditDefault,
      archiveEdit: json['archiveEdit'] ?? canEditDefault,
      archiveDelete: json['archiveDelete'] ?? canDeleteDefault,
    );
  }
}

class ReportArchive {
  final String id;
  final String projectName;
  final DateTime date;
  final Uint8List pdfBytes;

  ReportArchive({
    required this.id,
    required this.projectName,
    required this.date,
    required this.pdfBytes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectName': projectName,
        'date': date.toIso8601String(),
        'pdfBytes': pdfBytes.length > 100 * 1024 ? '' : base64Encode(pdfBytes),
      };

  factory ReportArchive.fromJson(Map<String, dynamic> json) => ReportArchive(
        id: json['id'] ?? '',
        projectName: json['projectName'] ?? '',
        date: DateTime.parse(json['date']),
        pdfBytes: base64Decode(json['pdfBytes'] ?? ''),
      );
}

class AttachmentItem {
  final String name;
  final String extension;
  final Uint8List bytes;
  final DateTime date;

  AttachmentItem({
    required this.name,
    required this.extension,
    required this.bytes,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'extension': extension,
        'bytes': bytes.length > 100 * 1024 ? '' : base64Encode(bytes),
        'date': date.toIso8601String(),
      };

  factory AttachmentItem.fromJson(Map<String, dynamic> json) =>
      AttachmentItem(
        name: json['name'] ?? 'ملف_هندسي',
        extension: json['extension'] ?? 'jpg',
        bytes: base64Decode(json['bytes'] ?? ''),
        date: json['date'] != null
            ? DateTime.tryParse(json['date']) ?? DateTime.now()
            : DateTime.now(),
      );
}

class ExpenseEntry {
  final String description;
  final double amount;
  final DateTime date;

  ExpenseEntry({
    required this.description,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'description': description,
        'amount': amount,
        'date': date.toIso8601String(),
      };

  factory ExpenseEntry.fromJson(Map<String, dynamic> json) => ExpenseEntry(
        description: json['description'] ?? '',
        amount: (json['amount'] ?? 0).toDouble(),
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      );
}

class ProjectTask {
  String name;
  String status;
  double progress;
  DateTime? startDate;
  DateTime? endDate;
  String? assignedTo;
  DateTime? dueDate;
  String? milestone;
  double allocatedBudget;

  ProjectTask({
    required this.name,
    required this.status,
    required this.progress,
    this.startDate,
    this.endDate,
    this.assignedTo,
    this.dueDate,
    this.milestone,
    this.allocatedBudget = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'status': status,
        'progress': progress,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'assignedTo': assignedTo,
        'dueDate': dueDate?.toIso8601String(),
        'milestone': milestone,
        'allocatedBudget': allocatedBudget,
      };

  factory ProjectTask.fromJson(Map<String, dynamic> json) => ProjectTask(
        name: json['name'] ?? '',
        status: json['status'] ?? '',
        progress: (json['progress'] ?? 0).toDouble(),
        startDate: json['startDate'] != null
            ? DateTime.tryParse(json['startDate'])
            : null,
        endDate: json['endDate'] != null
            ? DateTime.tryParse(json['endDate'])
            : null,
        assignedTo: json['assignedTo'],
        dueDate: json['dueDate'] != null
            ? DateTime.tryParse(json['dueDate'])
            : null,
        milestone: json['milestone'],
        allocatedBudget: (json['allocatedBudget'] ?? 0.0).toDouble(),
      );
}

class ProjectData {
  String name;
  String manager;
  double budget;
  double spent;
  String status;
  String currency;
  String location;
  DateTime? startDate;
  DateTime? endDate;
  List<String> notes;
  List<ProjectTask> tasks;
  List<AttachmentItem> attachments;
  List<ReportArchive> archives;
  List<ExpenseEntry> expenseHistory;
  List<CadPin> cadPins;
  bool isCompleted;
  bool isDeleted;

  ProjectData({
    required this.name,
    required this.manager,
    required this.budget,
    required this.spent,
    required this.status,
    this.currency = 'USD',
    this.location = '',
    this.startDate,
    this.endDate,
    required this.notes,
    required this.tasks,
    required this.attachments,
    required this.archives,
    List<ExpenseEntry>? expenseHistory,
    List<CadPin>? cadPins,
    this.isCompleted = false,
    this.isDeleted = false,
  }) : expenseHistory = expenseHistory ?? [],
       cadPins = cadPins ?? [];

  double get remaining => budget - spent;

  int? get daysRemaining {
    if (endDate == null) return null;
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final deadline = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return deadline.difference(today).inDays;
  }

  bool get isNearingDeadline {
    if (isCompleted || endDate == null) return false;
    final days = daysRemaining;
    return days != null && days >= 0 && days <= 30;
  }

  bool get isOverdue {
    if (isCompleted || endDate == null) return false;
    final days = daysRemaining;
    return days != null && days < 0;
  }

  double get totalProgress {
    if (tasks.isEmpty) return 0.0;
    double sum = tasks.fold(
        0.0, (prev, element) => prev + element.progress);
    return sum / tasks.length;
  }

  int get completedTasks =>
      tasks.where((t) => t.progress == 1.0).length;
  int get notStartedTasks =>
      tasks.where((t) => t.progress == 0.0).length;
  int get inProgressTasks =>
      tasks.length - completedTasks - notStartedTasks;

  Color get statusColor {
    if (status.contains('أخضر') || status.contains('Green')) return const Color(0xFF27AE60);
    if (status.contains('أحمر') || status.contains('Red')) return const Color(0xFFC0392B);
    if (status.contains('أصفر') || status.contains('Yellow')) return const Color(0xFFF39C12);
    if (status.contains('رمادي') || status.contains('Gray')) return Colors.grey;
    if (status.contains('أزرق') || status.contains('Blue')) return const Color(0xFF2980B9);
    return const Color(0xFF27AE60);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'manager': manager,
        'budget': budget,
        'spent': spent,
        'status': status,
        'currency': currency,
        'location': location,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'notes': notes,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'attachments': attachments.map((e) => e.toJson()).toList(),
        'archives': archives.map((e) => e.toJson()).toList(),
        'expenseHistory': expenseHistory.map((e) => e.toJson()).toList(),
        'cadPins': cadPins.map((e) => e.toJson()).toList(),
        'isCompleted': isCompleted,
        'isDeleted': isDeleted,
      };

  factory ProjectData.fromJson(Map<String, dynamic> json) => ProjectData(
        name: json['name'] ?? '',
        manager: json['manager'] ?? '',
        budget: (json['budget'] ?? 0).toDouble(),
        spent: (json['spent'] ?? 0).toDouble(),
        status: json['status'] ?? '',
        currency: json['currency'] ?? 'USD',
        location: json['location'] ?? '',
        startDate: json['startDate'] != null
            ? DateTime.tryParse(json['startDate'])
            : null,
        endDate: json['endDate'] != null
            ? DateTime.tryParse(json['endDate'])
            : null,
        notes: List<String>.from(json['notes'] ?? []),
        tasks: (json['tasks'] as List?)
                ?.map((t) => ProjectTask.fromJson(t as Map<String, dynamic>))
                .toList() ??
            [],
        attachments: (json['attachments'] as List?)
                ?.map((e) =>
                    AttachmentItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        archives: (json['archives'] as List?)
                ?.map((e) =>
                    ReportArchive.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        expenseHistory: (json['expenseHistory'] as List?)
                ?.map((e) =>
                    ExpenseEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        cadPins: (json['cadPins'] as List?)
                ?.map((e) => CadPin.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        isCompleted: json['isCompleted'] ?? false,
        isDeleted: json['isDeleted'] ?? false,
      );
}

class CadPin {
  final String id;
  final double x;
  final double y;
  final String label;
  final String description;
  final String? associatedTaskName;

  CadPin({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
    required this.description,
    this.associatedTaskName,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'label': label,
        'description': description,
        'associatedTaskName': associatedTaskName,
      };

  factory CadPin.fromJson(Map<String, dynamic> json) => CadPin(
        id: json['id'] ?? '',
        x: (json['x'] ?? 0.0).toDouble(),
        y: (json['y'] ?? 0.0).toDouble(),
        label: json['label'] ?? '',
        description: json['description'] ?? '',
        associatedTaskName: json['associatedTaskName'],
      );
}

class UserActionLog {
  final String id;
  final String username;
  final String action;
  final String category;
  final DateTime timestamp;
  final String? details;

  UserActionLog({
    required this.id,
    required this.username,
    required this.action,
    required this.category,
    required this.timestamp,
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'action': action,
        'category': category,
        'timestamp': timestamp.toIso8601String(),
        'details': details,
      };

  factory UserActionLog.fromJson(Map<String, dynamic> json) => UserActionLog(
        id: json['id'] ?? '',
        username: json['username'] ?? '',
        action: json['action'] ?? '',
        category: json['category'] ?? '',
        timestamp: json['timestamp'] != null
            ? DateTime.tryParse(json['timestamp']) ?? DateTime.now()
            : DateTime.now(),
        details: json['details'],
      );
}


