import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'package:flutter/foundation.dart';

abstract class DataService {
  Future<List<AppUser>> loadUsers();
  Future<void> saveUsers(List<AppUser> users);

  Future<List<ProjectData>> loadProjects();
  Future<void> saveProjects(List<ProjectData> projects);

  Future<Map<String, String>> loadCompanySettings();
  Future<void> saveCompanySettings(Map<String, String> settings);

  Future<List<UserActionLog>> loadActionLogs();
  Future<void> saveActionLogs(List<UserActionLog> logs);
  Future<void> logAction(String username, String action, String category, {String? details});
}

class LocalDataService implements DataService {
  static const String _usersKey = 'app_users_list';
  static const String _projectsKey = 'projectsData';
  static const String _actionLogsKey = 'app_user_action_logs';
  static const String _companySettingsPrefix = 'company_settings_';

  Box get _box => Hive.box('app_data_box');

  /// Migrates data from SharedPreferences to Hive if Hive is currently empty
  Future<void> migrateIfNeeded() async {
    try {
      if (_box.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        
        // Migrate users
        final users = prefs.getString(_usersKey);
        if (users != null) {
          await _box.put(_usersKey, users);
        }
        
        // Migrate projects
        final projects = prefs.getString(_projectsKey);
        if (projects != null) {
          await _box.put(_projectsKey, projects);
        }

        // Migrate logs
        final logs = prefs.getString(_actionLogsKey);
        if (logs != null) {
          await _box.put(_actionLogsKey, logs);
        }

        // Migrate company settings
        final companyKeys = ['companyName', 'companyPhone', 'companyEmail', 'companyAddress', 'companyLogo'];
        for (final key in companyKeys) {
          final val = prefs.getString(key);
          if (val != null) {
            await _box.put(_companySettingsPrefix + key, val);
          }
        }
      }
    } catch (e) {
      debugPrint('Migration error: $e');
    }
  }

  @override
  Future<List<AppUser>> loadUsers() async {
    await migrateIfNeeded();
    final String? saved = _box.get(_usersKey);
    if (saved != null) {
      final List decoded = jsonDecode(saved);
      return decoded.map((e) => AppUser.fromJson(e)).toList();
    } else {
      // Default Admin User
      final admin = AppUser(
        username: 'admin',
        password: '123',
        role: 'admin',
        canDelete: true,
        canEdit: true,
        canRead: true,
        accessibleProjectNames: [],
        summaryRead: true,
        summaryAdd: true,
        summaryEdit: true,
        summaryDelete: true,
        tasksRead: true,
        tasksAdd: true,
        tasksEdit: true,
        tasksDelete: true,
        financeRead: true,
        financeAdd: true,
        financeEdit: true,
        financeDelete: true,
        attachmentsRead: true,
        attachmentsAdd: true,
        attachmentsEdit: true,
        attachmentsDelete: true,
        archiveRead: true,
        archiveAdd: true,
        archiveEdit: true,
        archiveDelete: true,
      );
      final list = [admin];
      await saveUsers(list);
      return list;
    }
  }

  @override
  Future<void> saveUsers(List<AppUser> users) async {
    try {
      await _box.put(
        _usersKey,
        jsonEncode(users.map((u) => u.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Warning: Failed to save users to Hive: $e');
    }
  }

  @override
  Future<List<ProjectData>> loadProjects() async {
    await migrateIfNeeded();
    final String? saved = _box.get(_projectsKey);
    if (saved != null) {
      final List decoded = jsonDecode(saved);
      return decoded.map((e) => ProjectData.fromJson(e)).toList();
    } else {
      // Default initial projects
      final initialProjects = [
        ProjectData(
          name: 'مشروع برج الأعمال السكني',
          manager: 'م. أحمد القحطاني',
          budget: 2500000,
          spent: 1850000,
          status: 'يسير حسب الخطة (أخضر)',
          currency: 'USD',
          location: 'غازي عنتاب، الجمهورية التركية',
          startDate: DateTime(2025, 1, 15),
          endDate: DateTime(2026, 12, 30),
          notes: ['تم الانتهاء من صب القواعد بنجاح.'],
          tasks: [
            ProjectTask(
              name: 'أعمال الحفر والإحلال',
              status: 'تم الإنهاء',
              progress: 1.0,
            ),
            ProjectTask(
              name: 'أساسات المبنى',
              status: 'قيد العمل',
              progress: 0.80,
            ),
          ],
          attachments: [],
          archives: [],
          expenseHistory: [
            ExpenseEntry(
              description: 'مواد بناء أساسية',
              amount: 850000,
              date: DateTime(2025, 2, 1),
            ),
            ExpenseEntry(
              description: 'أجور العمال',
              amount: 600000,
              date: DateTime(2025, 4, 15),
            ),
            ExpenseEntry(
              description: 'معدات الحفر',
              amount: 400000,
              date: DateTime(2025, 6, 10),
            ),
          ],
        ),
      ];
      await saveProjects(initialProjects);
      return initialProjects;
    }
  }

  @override
  Future<void> saveProjects(List<ProjectData> projects) async {
    try {
      await _box.put(
        _projectsKey,
        jsonEncode(projects.map((p) => p.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Warning: Failed to save projects to Hive: $e');
    }
  }

  @override
  Future<Map<String, String>> loadCompanySettings() async {
    await migrateIfNeeded();
    return {
      'companyName': _box.get('${_companySettingsPrefix}companyName') ?? 'شركة الهندسة والمقاولات الحديثة',
      'companyPhone': _box.get('${_companySettingsPrefix}companyPhone') ?? '0500000000',
      'companyEmail': _box.get('${_companySettingsPrefix}companyEmail') ?? 'info@company.com',
      'companyAddress': _box.get('${_companySettingsPrefix}companyAddress') ?? 'ص.ب 12345 - الجمهورية التركية',
      'companyLogo': _box.get('${_companySettingsPrefix}companyLogo') ?? '',
    };
  }

  @override
  Future<void> saveCompanySettings(Map<String, String> settings) async {
    try {
      for (final entry in settings.entries) {
        await _box.put('$_companySettingsPrefix${entry.key}', entry.value);
      }
    } catch (e) {
      debugPrint('Warning: Failed to save company settings to Hive: $e');
    }
  }

  @override
  Future<List<UserActionLog>> loadActionLogs() async {
    await migrateIfNeeded();
    final String? saved = _box.get(_actionLogsKey);
    if (saved != null) {
      final List decoded = jsonDecode(saved);
      return decoded.map((e) => UserActionLog.fromJson(e)).toList();
    }
    return [];
  }

  @override
  Future<void> saveActionLogs(List<UserActionLog> logs) async {
    try {
      await _box.put(
        _actionLogsKey,
        jsonEncode(logs.map((l) => l.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Warning: Failed to save action logs to Hive: $e');
    }
  }

  @override
  Future<void> logAction(String username, String action, String category, {String? details}) async {
    try {
      final logs = await loadActionLogs();
      final newLog = UserActionLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        username: username,
        action: action,
        category: category,
        timestamp: DateTime.now(),
        details: details,
      );
      if (logs.length >= 2000) {
        logs.removeAt(0);
      }
      logs.add(newLog);
      await saveActionLogs(logs);
    } catch (e) {
      debugPrint('Warning: Failed to log action in Hive: $e');
    }
  }
}
