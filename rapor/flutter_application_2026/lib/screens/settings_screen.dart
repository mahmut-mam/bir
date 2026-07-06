import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../services/data_service.dart';
import '../main.dart';

/// شاشة الإعدادات الموحدة — تحتوي على:
/// 1. إدارة المستخدمين وصلاحياتهم
/// 2. إعدادات جهاز البصمة
/// 3. إعدادات التطبيق (لغة / مظهر / شركة)
class SettingsScreen extends StatefulWidget {
  final AppUser currentUser;

  const SettingsScreen({super.key, required this.currentUser});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DataService _ds = LocalDataService();

  List<AppUser> _users = [];
  Map<String, String> _companySettings = {};
  List<ProjectData> _projects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final isAdmin = widget.currentUser.role == 'admin';
    if (isAdmin) {
      _tabController = TabController(length: 3, vsync: this);
    }
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final users = await _ds.loadUsers();
    final comp = await _ds.loadCompanySettings();
    final projects = await _ds.loadProjects();
    setState(() {
      _users = users;
      _companySettings = comp;
      _projects = projects;
      _loading = false;
    });
  }

  @override
  void dispose() {
    if (widget.currentUser.role == 'admin') {
      _tabController.dispose();
    }
    super.dispose();
  }

  bool get _isAdmin => widget.currentUser.role == 'admin';

  @override
  Widget build(BuildContext context) {
    final appState = context.findAncestorStateOfType<EngineeringReportAppState>();
    final isDark = appState?.isDark ?? false;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1923) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(context.tr('settings'),
            style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1F4E78),
        bottom: _isAdmin
            ? TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                indicatorColor: Colors.white,
                tabs: [
                  const Tab(icon: Icon(Icons.settings_applications_rounded), text: 'التطبيق'),
                  const Tab(icon: Icon(Icons.manage_accounts_rounded), text: 'المستخدمون'),
                  const Tab(icon: Icon(Icons.history_rounded), text: 'النشاطات'),
                ],
              )
            : null,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1F4E78)))
          : _isAdmin
              ? TabBarView(
                  controller: _tabController,
                  children: [
                    _AppSettingsTab(
                      companySettings: _companySettings,
                      isDark: isDark,
                      onSave: (s) async {
                        await _ds.saveCompanySettings(s);
                        setState(() => _companySettings = s);
                        await _ds.logAction(widget.currentUser.username, 'تحديث إعدادات الشركة والتطبيق', 'Settings');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: const Text('تم حفظ إعدادات التطبيق', style: TextStyle(fontFamily: 'Tajawal')),
                            backgroundColor: Colors.green.shade700,
                            behavior: SnackBarBehavior.floating,
                          ));
                        }
                      },
                    ),
                    _UsersManagementTab(
                      users: _users,
                      projects: _projects,
                      isDark: isDark,
                      currentUser: widget.currentUser,
                      onUsersChanged: (updated) async {
                        await _ds.saveUsers(updated);
                        setState(() => _users = updated);
                      },
                    ),
                    _ActivityLogTab(
                      isDark: isDark,
                      currentUser: widget.currentUser,
                    ),
                  ],
                )
              : _AppSettingsTab(
                  companySettings: _companySettings,
                  isDark: isDark,
                  onSave: (s) async {
                    await _ds.saveCompanySettings(s);
                    setState(() => _companySettings = s);
                    await _ds.logAction(widget.currentUser.username, 'تحديث إعدادات الشركة والتطبيق', 'Settings');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: const Text('تم حفظ إعدادات التطبيق', style: TextStyle(fontFamily: 'Tajawal')),
                        backgroundColor: Colors.green.shade700,
                        behavior: SnackBarBehavior.floating,
                      ));
                    }
                  },
                ),
    );
  }
}

// ══════════════════════════════════════════════════════
// Tab 1: إعدادات التطبيق (شركة + مظهر + لغة)
// ══════════════════════════════════════════════════════
class _AppSettingsTab extends StatefulWidget {
  final Map<String, String> companySettings;
  final bool isDark;
  final Function(Map<String, String>) onSave;

  const _AppSettingsTab(
      {required this.companySettings, required this.isDark, required this.onSave});

  @override
  State<_AppSettingsTab> createState() => _AppSettingsTabState();
}

class _AppSettingsTabState extends State<_AppSettingsTab> {
  late TextEditingController _companyNameCtrl;
  late TextEditingController _companyNameArCtrl;
  late TextEditingController _companyPhoneCtrl;
  late TextEditingController _companyEmailCtrl;
  late TextEditingController _companyAddressCtrl;
  late TextEditingController _logoTextCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.companySettings;
    _companyNameCtrl = TextEditingController(text: s['companyName'] ?? 'BİR KALEM MİMARLIK');
    _companyNameArCtrl = TextEditingController(text: s['companyNameAr'] ?? 'بير قلم للهندسة المعمارية');
    _companyPhoneCtrl = TextEditingController(text: s['phone'] ?? '');
    _companyEmailCtrl = TextEditingController(text: s['email'] ?? '');
    _companyAddressCtrl = TextEditingController(text: s['address'] ?? '');
    _logoTextCtrl = TextEditingController(text: s['logoText'] ?? 'BİR');
  }

  @override
  void dispose() {
    for (final c in [_companyNameCtrl, _companyNameArCtrl, _companyPhoneCtrl,
        _companyEmailCtrl, _companyAddressCtrl, _logoTextCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.findAncestorStateOfType<EngineeringReportAppState>();
    final isDark = widget.isDark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── مظهر التطبيق ─────────────────────────
          _SectionCard(
            title: '🎨  مظهر التطبيق',
            isDark: isDark,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    appState?.isDark ?? false ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: const Color(0xFF1F4E78),
                  ),
                  title: const Text('وضع الألوان', style: TextStyle(fontFamily: 'Tajawal')),
                  subtitle: Text(
                    appState?.isDark ?? false ? 'الوضع الداكن' : 'الوضع الفاتح',
                    style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12),
                  ),
                  trailing: Switch(
                    value: appState?.isDark ?? false,
                    activeThumbColor: const Color(0xFF1F4E78),
                    onChanged: (_) => appState?.toggleTheme(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: Color(0xFF1F4E78)),
                  title: const Text('لغة التطبيق', style: TextStyle(fontFamily: 'Tajawal')),
                  subtitle: Text(
                    appState?.lang == 'ar' ? 'العربية' : 'English',
                    style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12),
                  ),
                  trailing: Switch(
                    value: appState?.lang == 'en',
                    activeThumbColor: const Color(0xFF1F4E78),
                    onChanged: (_) => appState?.toggleLang(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── بيانات الشركة ─────────────────────────
          _SectionCard(
            title: '🏢  بيانات الشركة',
            isDark: isDark,
            child: Column(
              children: [
                _SettingsField(_companyNameCtrl, 'اسم الشركة (English)', Icons.business_rounded, isDark),
                const SizedBox(height: 12),
                _SettingsField(_companyNameArCtrl, 'اسم الشركة (عربي)', Icons.business_center_rounded, isDark),
                const SizedBox(height: 12),
                _SettingsField(_logoTextCtrl, 'نص الشعار المختصر', Icons.badge_rounded, isDark),
                const SizedBox(height: 12),
                _SettingsField(_companyPhoneCtrl, 'رقم الهاتف', Icons.phone_rounded, isDark,
                    type: TextInputType.phone),
                const SizedBox(height: 12),
                _SettingsField(_companyEmailCtrl, 'البريد الإلكتروني', Icons.email_rounded, isDark,
                    type: TextInputType.emailAddress),
                const SizedBox(height: 12),
                _SettingsField(_companyAddressCtrl, 'العنوان', Icons.location_on_rounded, isDark),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1F4E78),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                widget.onSave({
                  'companyName': _companyNameCtrl.text.trim(),
                  'companyNameAr': _companyNameArCtrl.text.trim(),
                  'logoText': _logoTextCtrl.text.trim(),
                  'phone': _companyPhoneCtrl.text.trim(),
                  'email': _companyEmailCtrl.text.trim(),
                  'address': _companyAddressCtrl.text.trim(),
                });
              },
              icon: const Icon(Icons.save_rounded, color: Colors.white),
              label: const Text('حفظ إعدادات التطبيق',
                  style: TextStyle(fontFamily: 'Tajawal', color: Colors.white, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}


// ══════════════════════════════════════════════════════
// Tab 3: إدارة المستخدمين
// ══════════════════════════════════════════════════════
class _UsersManagementTab extends StatelessWidget {
  final List<AppUser> users;
  final List<ProjectData> projects;
  final bool isDark;
  final AppUser currentUser;
  final Function(List<AppUser>) onUsersChanged;

  const _UsersManagementTab({
    required this.users,
    required this.projects,
    required this.isDark,
    required this.currentUser,
    required this.onUsersChanged,
  });

  Color _roleColor(String role) {
    if (role == 'admin') return Colors.purple.shade700;
    if (role == 'editor') return const Color(0xFF1F4E78);
    return Colors.grey.shade600;
  }

  String _roleLabel(String role) {
    if (role == 'admin') return 'مسؤول النظام';
    if (role == 'editor') return 'محرر';
    return 'قارئ';
  }

  void _showUserDialog(BuildContext context, {AppUser? user}) {
    final usernameCtrl = TextEditingController(text: user?.username ?? '');
    final passwordCtrl = TextEditingController(text: user?.password ?? '');
    String selectedRole = user?.role ?? 'viewer';
    final List<String> selectedProjects = List<String>.from(user?.accessibleProjectNames ?? []);

    // Permissions map
    final perms = {
      'summaryRead': user?.summaryRead ?? true,
      'summaryAdd': user?.summaryAdd ?? true,
      'summaryEdit': user?.summaryEdit ?? true,
      'summaryDelete': user?.summaryDelete ?? false,
      'tasksRead': user?.tasksRead ?? true,
      'tasksAdd': user?.tasksAdd ?? true,
      'tasksEdit': user?.tasksEdit ?? true,
      'tasksDelete': user?.tasksDelete ?? false,
      'financeRead': user?.financeRead ?? true,
      'financeAdd': user?.financeAdd ?? false,
      'financeEdit': user?.financeEdit ?? false,
      'financeDelete': user?.financeDelete ?? false,
      'attachmentsRead': user?.attachmentsRead ?? true,
      'attachmentsAdd': user?.attachmentsAdd ?? true,
      'attachmentsEdit': user?.attachmentsEdit ?? false,
      'attachmentsDelete': user?.attachmentsDelete ?? false,
      'archiveRead': user?.archiveRead ?? true,
      'archiveAdd': user?.archiveAdd ?? false,
      'archiveEdit': user?.archiveEdit ?? false,
      'archiveDelete': user?.archiveDelete ?? false,
    };

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void applyRoleDefaults(String role) {
            final isAdm = role == 'admin';
            final isEd = role == 'editor';
            setDialogState(() {
              for (final k in perms.keys) {
                if (k.endsWith('Read')) {
                  perms[k] = true;
                } else if (k.endsWith('Add') || k.endsWith('Edit')) {
                  perms[k] = isAdm || isEd;
                } else if (k.endsWith('Delete')) {
                  perms[k] = isAdm;
                }
              }
            });
          }

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: SizedBox(
              width: 540,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user == null ? 'إضافة مستخدم جديد' : 'تعديل: ${user.username}',
                        style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: usernameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المستخدم *',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                          border: OutlineInputBorder(),
                          labelStyle: TextStyle(fontFamily: 'Tajawal'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'كلمة المرور *',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                          border: OutlineInputBorder(),
                          labelStyle: TextStyle(fontFamily: 'Tajawal'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'الدور الوظيفي',
                          prefixIcon: Icon(Icons.admin_panel_settings_rounded),
                          border: OutlineInputBorder(),
                          labelStyle: TextStyle(fontFamily: 'Tajawal'),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'admin', child: Text('مسؤول النظام (Admin)', style: TextStyle(fontFamily: 'Tajawal'))),
                          DropdownMenuItem(value: 'editor', child: Text('محرر (Editor)', style: TextStyle(fontFamily: 'Tajawal'))),
                          DropdownMenuItem(value: 'viewer', child: Text('قارئ (Viewer)', style: TextStyle(fontFamily: 'Tajawal'))),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => selectedRole = v);
                            applyRoleDefaults(v);
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      const Text('الصلاحيات التفصيلية:', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 8),
                      _PermissionsGrid(perms: perms, onChanged: setDialogState),
                      if (selectedRole == 'viewer' && projects.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(context.tr('allowed_projects'),
                            style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 8),
                        Container(
                          height: 140,
                          decoration: BoxDecoration(
                            border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListView(
                            shrinkWrap: true,
                            children: projects
                                .map((p) => CheckboxListTile(
                                      title: Text(context.trDynamic(p.name),
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontFamily: 'Tajawal',
                                              color: isDark ? Colors.white70 : Colors.black87)),
                                      value: selectedProjects.contains(p.name),
                                      activeColor: const Color(0xFF1F4E78),
                                      onChanged: (v) => setDialogState(() {
                                        if (v == true) {
                                          selectedProjects.add(p.name);
                                        } else {
                                          selectedProjects.remove(p.name);
                                        }
                                      }),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('إلغاء', style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal')),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F4E78)),
                            onPressed: () async {
                              if (usernameCtrl.text.isEmpty || passwordCtrl.text.isEmpty) return;
                              final newUser = AppUser(
                                username: usernameCtrl.text.trim(),
                                password: passwordCtrl.text,
                                role: selectedRole,
                                canRead: true,
                                canEdit: selectedRole == 'admin' || selectedRole == 'editor',
                                canDelete: selectedRole == 'admin',
                                accessibleProjectNames: selectedRole == 'viewer' ? selectedProjects : [],
                                summaryRead: perms['summaryRead']!,
                                summaryAdd: perms['summaryAdd']!,
                                summaryEdit: perms['summaryEdit']!,
                                summaryDelete: perms['summaryDelete']!,
                                tasksRead: perms['tasksRead']!,
                                tasksAdd: perms['tasksAdd']!,
                                tasksEdit: perms['tasksEdit']!,
                                tasksDelete: perms['tasksDelete']!,
                                financeRead: perms['financeRead']!,
                                financeAdd: perms['financeAdd']!,
                                financeEdit: perms['financeEdit']!,
                                financeDelete: perms['financeDelete']!,
                                attachmentsRead: perms['attachmentsRead']!,
                                attachmentsAdd: perms['attachmentsAdd']!,
                                attachmentsEdit: perms['attachmentsEdit']!,
                                attachmentsDelete: perms['attachmentsDelete']!,
                                archiveRead: perms['archiveRead']!,
                                archiveAdd: perms['archiveAdd']!,
                                archiveEdit: perms['archiveEdit']!,
                                archiveDelete: perms['archiveDelete']!,
                              );
                              final updatedUsers = List<AppUser>.from(users);
                              String logActionMsg;
                              if (user != null) {
                                final idx = updatedUsers.indexWhere((u) => u.username == user.username);
                                if (idx != -1) updatedUsers[idx] = newUser;
                                logActionMsg = 'تعديل صلاحيات/بيانات المستخدم: "${newUser.username}"';
                              } else {
                                updatedUsers.add(newUser);
                                logActionMsg = 'إضافة مستخدم جديد: "${newUser.username}"';
                              }
                              onUsersChanged(updatedUsers);
                              Navigator.pop(ctx);
                              await LocalDataService().logAction(
                                currentUser.username,
                                logActionMsg,
                                'Users',
                                details: newUser.username,
                              );
                            },
                            child: const Text('حفظ', style: TextStyle(fontFamily: 'Tajawal', color: Colors.white)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1F4E78),
        child: const Icon(Icons.person_add_rounded, color: Colors.white),
        onPressed: () => _showUserDialog(context),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (ctx, i) {
          final u = users[i];
          final isSelf = u.username == currentUser.username;
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: isDark ? const Color(0xFF1C2530) : Colors.white,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              leading: CircleAvatar(
                backgroundColor: _roleColor(u.role).withValues(alpha: 0.12),
                child: Text(
                  u.username.isNotEmpty ? u.username[0].toUpperCase() : '?',
                  style: TextStyle(color: _roleColor(u.role), fontWeight: FontWeight.bold),
                ),
              ),
              title: Row(children: [
                Text(u.username, style: TextStyle(
                    fontFamily: 'Tajawal', fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87)),
                if (isSelf) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade700.withValues(alpha: 0.1),
                      border: Border.all(color: Colors.green.shade700),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('أنت', style: TextStyle(fontSize: 10, color: Colors.green.shade700, fontFamily: 'Tajawal')),
                  ),
                ],
              ]),
              subtitle: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _roleColor(u.role).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_roleLabel(u.role),
                      style: TextStyle(fontSize: 11, color: _roleColor(u.role), fontFamily: 'Tajawal')),
                ),
              ]),
              trailing: isSelf
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: Colors.grey, size: 20),
                        onPressed: () => _showUserDialog(context, user: u),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade700, size: 20),
                        onPressed: () async {
                          final updated = List<AppUser>.from(users)
                            ..removeWhere((x) => x.username == u.username);
                          await LocalDataService().logAction(
                            currentUser.username,
                            'حذف المستخدم: "${u.username}"',
                            'Users',
                            details: u.username,
                          );
                          onUsersChanged(updated);
                        },
                      ),
                    ]),
            ),
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
// Permissions Grid widget
// ══════════════════════════════════════════════════════
class _PermissionsGrid extends StatelessWidget {
  final Map<String, bool> perms;
  final StateSetter onChanged;

  const _PermissionsGrid({required this.perms, required this.onChanged});

  static const sections = [
    ('ملخص المشروع', 'summary'),
    ('المهام', 'tasks'),
    ('المالية', 'finance'),
    ('المرفقات', 'attachments'),
    ('الأرشيف', 'archive'),
  ];

  @override
  Widget build(BuildContext context) {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
      columnWidths: const {
        0: FlexColumnWidth(2.5),
        1: FlexColumnWidth(1),
        2: FlexColumnWidth(1),
        3: FlexColumnWidth(1),
        4: FlexColumnWidth(1),
      },
      children: [
        // Header row
        TableRow(
          decoration: BoxDecoration(color: const Color(0xFF1F4E78).withValues(alpha: 0.08)),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text('القسم', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            for (final lbl in ['قراءة', 'إضافة', 'تعديل', 'حذف'])
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(lbl, textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 11)),
              ),
          ],
        ),
        // Data rows
        for (final (label, key) in sections)
          TableRow(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(label, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12)),
            ),
            for (final suffix in ['Read', 'Add', 'Edit', 'Delete'])
              Checkbox(
                value: perms['$key$suffix'] ?? false,
                activeColor: const Color(0xFF1F4E78),
                onChanged: (v) => onChanged(() => perms['$key$suffix'] = v ?? false),
              ),
          ]),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════
// Shared Widgets
// ══════════════════════════════════════════════════════
class _SectionCard extends StatelessWidget {
  final String title;
  final bool isDark;
  final Widget child;

  const _SectionCard({required this.title, required this.isDark, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C2530) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(
              fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13,
              color: isDark ? Colors.white70 : Colors.black54)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SettingsField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final bool isDark;
  final TextInputType type;

  const _SettingsField(this.ctrl, this.label, this.icon, this.isDark, {
    this.type = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      style: TextStyle(fontFamily: 'Tajawal', color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF1F4E78)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF1F4E78), width: 1.5),
        ),
        labelStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }
}

class _ActivityLogTab extends StatefulWidget {
  final bool isDark;
  final AppUser currentUser;

  const _ActivityLogTab({required this.isDark, required this.currentUser});

  @override
  State<_ActivityLogTab> createState() => _ActivityLogTabState();
}

class _ActivityLogTabState extends State<_ActivityLogTab> {
  final DataService _ds = LocalDataService();
  List<UserActionLog> _allLogs = [];
  List<UserActionLog> _filteredLogs = [];
  bool _loading = true;
  String _searchQuery = '';
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _loading = true);
    final logs = await _ds.loadActionLogs();
    // Sort logs descending (newest first)
    logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() {
      _allLogs = logs;
      _loading = false;
      _applyFilter();
    });
  }

  void _applyFilter() {
    setState(() {
      _filteredLogs = _allLogs.where((log) {
        final matchSearch = _searchQuery.isEmpty ||
            log.username.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            log.action.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (log.details?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
        
        final matchCategory = _selectedCategory == 'all' ||
            log.category.toLowerCase() == _selectedCategory.toLowerCase();
            
        return matchSearch && matchCategory;
      }).toList();
    });
  }

  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('clear_logs')),
        content: Text(context.tr('clear_logs_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _ds.saveActionLogs([]);
      await _ds.logAction(widget.currentUser.username, 'مسح سجل النشاطات بالكامل', 'Settings');
      _loadLogs();
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'auth':
        return Icons.security_rounded;
      case 'projects':
        return Icons.folder_copy_rounded;
      case 'tasks':
        return Icons.playlist_add_check_rounded;
      case 'finance':
        return Icons.account_balance_wallet_rounded;
      case 'users':
        return Icons.people_rounded;
      case 'settings':
        return Icons.settings_rounded;
      case 'attachments':
        return Icons.attach_file_rounded;
      case 'archive':
        return Icons.archive_rounded;
      case 'notes':
        return Icons.rate_review_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'auth':
        return Colors.teal;
      case 'projects':
        return const Color(0xFF1F4E78);
      case 'tasks':
        return Colors.orange.shade700;
      case 'finance':
        return Colors.green.shade700;
      case 'users':
        return Colors.purple.shade700;
      case 'settings':
        return Colors.blueGrey;
      case 'attachments':
        return Colors.blue;
      case 'archive':
        return Colors.indigo;
      case 'notes':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF1F4E78)));
    }

    final categories = [
      {'key': 'all', 'label': context.lang == 'ar' ? 'الكل' : 'All'},
      {'key': 'auth', 'label': 'Auth'},
      {'key': 'projects', 'label': context.lang == 'ar' ? 'المشاريع' : 'Projects'},
      {'key': 'tasks', 'label': context.lang == 'ar' ? 'المهام' : 'Tasks'},
      {'key': 'finance', 'label': context.lang == 'ar' ? 'المالية' : 'Finance'},
      {'key': 'users', 'label': context.lang == 'ar' ? 'المستخدمين' : 'Users'},
      {'key': 'settings', 'label': context.lang == 'ar' ? 'الإعدادات' : 'Settings'},
      {'key': 'attachments', 'label': context.lang == 'ar' ? 'المرفقات' : 'Attachments'},
      {'key': 'archive', 'label': context.lang == 'ar' ? 'الأرشيف' : 'Archive'},
      {'key': 'notes', 'label': context.lang == 'ar' ? 'الملاحظات' : 'Notes'},
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _allLogs.isEmpty
          ? null
          : FloatingActionButton(
              backgroundColor: Colors.red.shade700,
              onPressed: _clearLogs,
              tooltip: context.tr('clear_logs'),
              child: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
            ),
      body: Column(
        children: [
          // Filter section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) {
                      _searchQuery = v;
                      _applyFilter();
                    },
                    decoration: InputDecoration(
                      hintText: context.tr('search_logs'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: widget.isDark ? const Color(0xFF1A2633) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: widget.isDark ? const Color(0xFF2A3D52) : Colors.grey.shade200),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      items: categories
                          .map((c) => DropdownMenuItem(
                                value: c['key'],
                                child: Text(c['label']!, style: const TextStyle(fontSize: 12, fontFamily: 'Tajawal')),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedCategory = v);
                          _applyFilter();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Logs list
          Expanded(
            child: _filteredLogs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_toggle_off_rounded, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('no_logs_yet'),
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: _filteredLogs.length,
                    itemBuilder: (ctx, i) {
                      final log = _filteredLogs[i];
                      final catColor = _getCategoryColor(log.category);
                      final formattedDate = '${log.timestamp.year}/${log.timestamp.month.toString().padLeft(2, '0')}/${log.timestamp.day.toString().padLeft(2, '0')} ${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}';

                      return Card(
                        elevation: 1,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: widget.isDark ? const Color(0xFF2A3D52) : Colors.grey.shade100),
                        ),
                        color: widget.isDark ? const Color(0xFF1C2530) : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Category icon
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: catColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(_getCategoryIcon(log.category), color: catColor, size: 22),
                              ),
                              const SizedBox(width: 14),
                              
                              // Log details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        // User badge
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1F4E78).withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            log.username,
                                            style: const TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              color: Color(0xFF1F4E78),
                                            ),
                                          ),
                                        ),
                                        
                                        // Timestamp
                                        Text(
                                          formattedDate,
                                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    
                                    // Action
                                    Text(
                                      log.action,
                                      style: TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: widget.isDark ? Colors.white : Colors.black87,
                                      ),
                                    ),
                                    
                                    // Details if any
                                    if (log.details != null && log.details!.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '${context.lang == 'ar' ? 'التفاصيل' : 'Details'}: ${log.details}',
                                        style: TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 11,
                                          color: widget.isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

