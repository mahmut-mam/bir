import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:printing/printing.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:image_picker/image_picker.dart';
import '../models/models.dart';
import '../services/data_service.dart';
import '../l10n/app_localizations.dart';
import '../widgets/widgets.dart';
import '../main.dart';
import 'login_screen.dart';
import 'project_dashboard.dart';
import 'settings_screen.dart';

class ProjectSelectionScreen extends StatefulWidget {
  final AppUser currentUser;
  const ProjectSelectionScreen({super.key, required this.currentUser});

  @override
  State<ProjectSelectionScreen> createState() =>
      _ProjectSelectionScreenState();
}

class _ProjectSelectionScreenState extends State<ProjectSelectionScreen> {
  bool _loading = true;
  List<ProjectData> _allProjects = [];
  List<ProjectData> _filteredProjects = [];
  final TextEditingController _searchCtrl = TextEditingController();
  String _filterStatus = 'all'; // Default translated key
  String _projectTab = 'active'; // 'active', 'completed', or 'deleted' (recycle bin)
  final DataService _dataService = LocalDataService();

  // Company profile fields
  String _companyName = 'شركة الهندسة والمقاولات الحديثة';
  String _companyPhone = '0500000000';
  String _companyEmail = 'info@company.com';
  String _companyAddress = 'ص.ب 12345 - الجمهورية التركية';
  Uint8List? _companyLogoBytes;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_applyFilter);
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    // Load projects
    final projects = await _dataService.loadProjects();
    _allProjects = projects;

    // Load company settings
    final settings = await _dataService.loadCompanySettings();
    _companyName = settings['companyName'] ?? _companyName;
    _companyPhone = settings['companyPhone'] ?? _companyPhone;
    _companyEmail = settings['companyEmail'] ?? _companyEmail;
    _companyAddress = settings['companyAddress'] ?? _companyAddress;
    final logo = settings['companyLogo'];
    if (logo != null && logo.isNotEmpty) {
      _companyLogoBytes = base64Decode(logo);
    }

    if (widget.currentUser.accessibleProjectNames.isNotEmpty) {
      _allProjects = _allProjects
          .where((p) =>
              widget.currentUser.accessibleProjectNames.contains(p.name))
          .toList();
    }

    _applyFilter();
    setState(() => _loading = false);
  }

  void _applyFilter() {
    final query = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filteredProjects = _allProjects.where((p) {
        if (_projectTab == 'active') {
          if (p.isDeleted || p.isCompleted) return false;
        } else if (_projectTab == 'completed') {
          if (p.isDeleted || !p.isCompleted) return false;
        } else if (_projectTab == 'deleted') {
          if (!p.isDeleted) return false;
        }

        final matchSearch = query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            context.trDynamic(p.name).toLowerCase().contains(query) ||
            p.manager.toLowerCase().contains(query) ||
            context.trDynamic(p.manager).toLowerCase().contains(query);
            
        // Map status filters to Arabic/English matches
        bool matchStatus = _filterStatus == 'all';
        if (!matchStatus) {
          final translatedStatus = context.trDynamic(p.status).toLowerCase();
          final origStatus = p.status.toLowerCase();
          if (_filterStatus == 'green' && (origStatus.contains('أخضر') || origStatus.contains('green') || translatedStatus.contains('green') || translatedStatus.contains('أخضر'))) matchStatus = true;
          if (_filterStatus == 'yellow' && (origStatus.contains('أصفر') || origStatus.contains('yellow') || translatedStatus.contains('yellow') || translatedStatus.contains('أصفر'))) matchStatus = true;
          if (_filterStatus == 'red' && (origStatus.contains('أحمر') || origStatus.contains('red') || translatedStatus.contains('red') || translatedStatus.contains('أحمر'))) matchStatus = true;
          if (_filterStatus == 'gray' && (origStatus.contains('رمادي') || origStatus.contains('gray') || translatedStatus.contains('gray') || translatedStatus.contains('رمادي'))) matchStatus = true;
          if (_filterStatus == 'blue' && (origStatus.contains('أزرق') || origStatus.contains('blue') || translatedStatus.contains('blue') || translatedStatus.contains('أزرق'))) matchStatus = true;
        }
        
        return matchSearch && matchStatus;
      }).toList();
    });
  }

  Future<void> _saveProjects() async {
    await _dataService.saveProjects(_allProjects);
  }

  Future<void> _deleteProject(int allIndex) async {
    final project = _allProjects[allIndex];
    setState(() {
      _allProjects[allIndex].isDeleted = true;
    });
    await _saveProjects();
    await _dataService.logAction(widget.currentUser.username, 'نقل المشروع "${project.name}" إلى سلة المحذوفات', 'Projects', details: project.name);
    _applyFilter();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('project_archived')),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _restoreProject(int allIndex) async {
    final project = _allProjects[allIndex];
    setState(() {
      _allProjects[allIndex].isDeleted = false;
    });
    await _saveProjects();
    await _dataService.logAction(widget.currentUser.username, 'استعادة المشروع "${project.name}" من سلة المحذوفات', 'Projects', details: project.name);
    _applyFilter();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('project_restored')),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _permanentlyDeleteProject(int allIndex) async {
    final project = _allProjects[allIndex];
    setState(() {
      _allProjects.removeAt(allIndex);
    });
    await _saveProjects();
    await _dataService.logAction(widget.currentUser.username, 'حذف المشروع "${project.name}" نهائياً', 'Projects', details: project.name);
    _applyFilter();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('project_deleted_permanently')),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _toggleProjectCompletion(int allIndex, bool completed) async {
    final project = _allProjects[allIndex];
    setState(() {
      _allProjects[allIndex].isCompleted = completed;
    });
    await _saveProjects();
    await _dataService.logAction(widget.currentUser.username, completed ? 'تمييز المشروع "${project.name}" كمكتمل' : 'إعادة المشروع "${project.name}" كنشط', 'Projects', details: project.name);
    _applyFilter();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('saved_success')),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _saveSettings() async {
    await _dataService.saveCompanySettings({
      'companyName': _companyName,
      'companyPhone': _companyPhone,
      'companyEmail': _companyEmail,
      'companyAddress': _companyAddress,
      'companyLogo': _companyLogoBytes != null
          ? base64Encode(_companyLogoBytes!)
          : '',
    });
    await _dataService.saveProjects(_allProjects);
  }

  void _showBackupRestoreDialog() {
    showDialog(
      context: context,
      builder: (dCtx) {
        final nav = Navigator.of(dCtx);
        final messenger = ScaffoldMessenger.of(context);
        final successMsg = context.tr('restore_success');
        final failedMsg = context.tr('restore_failed');
        return AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('backup_restore'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            // Export
            ListTile(
              dense: true,
              leading: const Icon(Icons.backup_rounded,
                  color: Color(0xFF16A085)),
              title: Text(context.tr('backup_export'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(context.tr('backup_export_sub'),
                  style: const TextStyle(fontSize: 11)),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A085)),
                onPressed: () async {
                  try {
                    final backup = jsonEncode({
                      'companyName': _companyName,
                      'companyPhone': _companyPhone,
                      'companyEmail': _companyEmail,
                      'companyAddress': _companyAddress,
                      'companyLogo': _companyLogoBytes != null
                          ? base64Encode(_companyLogoBytes!)
                          : null,
                      'allProjectsData': jsonEncode(_allProjects
                          .map((p) => p.toJson())
                          .toList()),
                    });
                    nav.pop();
                    await _dataService.logAction(widget.currentUser.username, 'تصدير نسخة احتياطية من البيانات', 'Settings');
                    await Printing.sharePdf(
                      bytes: utf8.encode(backup),
                      filename: 'engineering_report_backup.json',
                    );
                  } catch (e) {
                    debugPrint('Backup error: $e');
                  }
                },
                icon: const Icon(Icons.file_download_rounded),
                label: Text(context.tr('backup_download')),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            // Import
            ListTile(
              dense: true,
              leading: const Icon(Icons.restore_rounded,
                  color: Color(0xFFC0392B)),
              title: Text(context.tr('backup_restore_title'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(context.tr('backup_restore_sub'),
                  style: const TextStyle(fontSize: 11)),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red),
                onPressed: () async {
                  if (!widget.currentUser.canDelete) {
                    _showAccessDenied();
                    return;
                  }
                  try {
                    final res =
                        await fp.FilePicker.pickFiles(
                      type: fp.FileType.custom,
                      allowedExtensions: ['json'],
                      withData: true,
                    );
                    if (res != null &&
                        res.files.single.bytes != null) {
                      final content = utf8.decode(
                          res.files.single.bytes!);
                      final decoded = jsonDecode(content);
                      setState(() {
                        if (decoded['companyName'] != null) {
                          _companyName = decoded['companyName'];
                        }
                        if (decoded['companyPhone'] != null) {
                          _companyPhone = decoded['companyPhone'];
                        }
                        if (decoded['companyEmail'] != null) {
                          _companyEmail = decoded['companyEmail'];
                        }
                        if (decoded['companyAddress'] != null) {
                          _companyAddress = decoded['companyAddress'];
                        }
                        if (decoded['companyLogo'] != null) {
                          _companyLogoBytes =
                              base64Decode(decoded['companyLogo']);
                        }
                        if (decoded['allProjectsData'] != null) {
                          final List projs = jsonDecode(
                              decoded['allProjectsData']);
                          _allProjects.clear();
                          _allProjects.addAll(
                              projs.map((e) => ProjectData.fromJson(e)));
                        }
                      });
                      await _saveSettings();
                      await _dataService.logAction(widget.currentUser.username, 'استعادة نسخة احتياطية من البيانات', 'Settings');
                      _applyFilter();
                      nav.pop();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(successMsg),
                          backgroundColor: Colors.green.shade700,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  } catch (e) {
                    nav.pop();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(failedMsg),
                        backgroundColor: Colors.red.shade700,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(context.tr('upload_json_file')),
              ),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => nav.pop(),
                child: Text(context.tr('cancel'))),
          ],
        );
      },
    );
  }

  Future<void> _exportCSV() async {
    final buffer = StringBuffer();
    // Headers in CSV
    buffer.writeln('${context.tr('app_title')} - CSV');
    buffer.writeln('${context.tr('company_name_label')},${context.trDynamic(_companyName)}');
    buffer.writeln('');
    
    // Table headers
    buffer.writeln('Project Name,Manager,Status,Budget,Spent,Remaining,Progress,Location');
    for (final p in _allProjects) {
      final nameStr = context.trDynamic(p.name).replaceAll('"', '""');
      final managerStr = context.trDynamic(p.manager).replaceAll('"', '""');
      final statusStr = context.trDynamic(p.status).replaceAll('"', '""');
      final locationStr = context.trDynamic(p.location).replaceAll('"', '""');
      buffer.writeln(
          '"$nameStr","$managerStr","$statusStr",${p.budget},${p.spent},${p.remaining},"${(p.totalProgress * 100).toInt()}%","$locationStr"');
    }

    await Printing.sharePdf(
      bytes: utf8.encode(buffer.toString()),
      filename:
          'all_projects_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv',
    );
    await _dataService.logAction(widget.currentUser.username, 'تصدير بيانات المشاريع إلى CSV', 'Projects');
  }

  Future<void> _pickLogoImage(StateSetter dialogSetSt) async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      final bytes = await img.readAsBytes();
      dialogSetSt(() {
        _companyLogoBytes = bytes;
      });
    }
  }

  void _showCompanySettingsDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final nameCtrl = TextEditingController(text: _companyName);
    final phoneCtrl = TextEditingController(text: _companyPhone);
    final emailCtrl = TextEditingController(text: _companyEmail);
    final addrCtrl = TextEditingController(text: _companyAddress);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('company_settings'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('company_name_label')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('company_phone_label')),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('company_email_label')),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addrCtrl,
                decoration: InputDecoration(
                    labelText: context.tr('company_address_label')),
              ),
              const SizedBox(height: 16),
              Text(context.tr('company_logo_label'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _pickLogoImage(setSt),
                child: Container(
                  width: double.infinity,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _companyLogoBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_companyLogoBytes!,
                              fit: BoxFit.contain),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_photo_alternate_rounded,
                                color: Colors.grey, size: 36),
                            const SizedBox(height: 4),
                            Text(context.tr('company_logo_label'),
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                setState(() {
                  _companyName = nameCtrl.text;
                  _companyPhone = phoneCtrl.text;
                  _companyEmail = emailCtrl.text;
                  _companyAddress = addrCtrl.text;
                });
                await _saveSettings();
                await _dataService.logAction(widget.currentUser.username, 'تحديث إعدادات الشركة', 'Settings');
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(context.tr('save_changes')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddProjectDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final managerArCtrl = TextEditingController();
    final managerEnCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final locationArCtrl = TextEditingController();
    final locationEnCtrl = TextEditingController();
    String selectedCurrency = 'USD';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('add_new_project'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: nameArCtrl,
                  decoration:
                      InputDecoration(labelText: '${context.tr('project_name_req')} (العربية)')),
              const SizedBox(height: 12),
              TextField(
                  controller: nameEnCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Project Name (English)')),
              const SizedBox(height: 12),
              TextField(
                  controller: managerArCtrl,
                  decoration:
                      InputDecoration(labelText: '${context.tr('manager_name')} (العربية)')),
              const SizedBox(height: 12),
              TextField(
                  controller: managerEnCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Project Engineer (English)')),
              const SizedBox(height: 12),
              TextField(
                  controller: budgetCtrl,
                  decoration: InputDecoration(
                      labelText: context.tr('total_budget_req')),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(
                  controller: locationArCtrl,
                  decoration:
                      InputDecoration(labelText: '${context.tr('project_location')} (العربية)')),
              const SizedBox(height: 12),
              TextField(
                  controller: locationEnCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Project Location (English)')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCurrency,
                decoration:
                    InputDecoration(labelText: context.tr('currency')),
                items: ['SAR', 'USD', 'EUR', 'AED', 'KWD', 'QAR']
                    .map((c) =>
                        DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setSt(() => selectedCurrency = v!),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('cancel'))),
            FilledButton(
              onPressed: () async {
                if (nameArCtrl.text.isNotEmpty &&
                    budgetCtrl.text.isNotEmpty) {
                  final nameVal = nameEnCtrl.text.isEmpty
                      ? nameArCtrl.text.trim()
                      : '${nameArCtrl.text.trim()} | ${nameEnCtrl.text.trim()}';
                  final managerVal = managerArCtrl.text.isEmpty && managerEnCtrl.text.isEmpty
                      ? 'TBD'
                      : managerEnCtrl.text.isEmpty
                          ? managerArCtrl.text.trim()
                          : '${managerArCtrl.text.trim()} | ${managerEnCtrl.text.trim()}';
                  final locationVal = locationEnCtrl.text.isEmpty
                      ? locationArCtrl.text.trim()
                      : '${locationArCtrl.text.trim()} | ${locationEnCtrl.text.trim()}';

                  final newProject = ProjectData(
                    name: nameVal,
                    manager: managerVal,
                    budget:
                        double.tryParse(budgetCtrl.text) ?? 0,
                    spent: 0,
                    status: context.tr('green'), // Save status
                    currency: selectedCurrency,
                    location: locationVal,
                    notes: [],
                    tasks: [],
                    attachments: [],
                    archives: [],
                  );
                  _allProjects.add(newProject);
                  await _saveProjects();
                  await _dataService.logAction(widget.currentUser.username, 'إضافة مشروع جديد "${newProject.name}"', 'Projects', details: newProject.name);
                  _applyFilter();
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: Text(context.tr('add')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAccessDenied() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Icon(Icons.gpp_bad_rounded, color: Colors.red),
          const SizedBox(width: 10),
          Text(context.tr('insufficient_permission')),
        ]),
        content: Text(context.tr('permission_error_msg')),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('ok'))),
        ],
      ),
    );
  }


  // Global stats for header
  List<ProjectData> get _nonDeletedProjects => _allProjects.where((p) => !p.isDeleted).toList();
  double get _totalSpent =>
      _nonDeletedProjects.fold(0, (s, p) => s + p.spent);
  double get _avgProgress => _nonDeletedProjects.isEmpty
      ? 0
      : _nonDeletedProjects.fold(0.0, (s, p) => s + p.totalProgress) /
          _nonDeletedProjects.length;

  @override
  Widget build(BuildContext context) {
    final appState = context.findAncestorStateOfType<EngineeringReportAppState>();
    final isDark = appState?.isDark ?? false;

    if (_loading) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF1F4E78))));
    }

    final List<Map<String, String>> statusFilters = [
      {'key': 'all', 'label': context.tr('all')},
      {'key': 'green', 'label': context.tr('green')},
      {'key': 'yellow', 'label': context.tr('yellow')},
      {'key': 'red', 'label': context.tr('red')},
      {'key': 'gray', 'label': context.tr('gray')},
      {'key': 'blue', 'label': context.tr('blue')},
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('projects_title')),
        actions: [
          // Language Toggle
          IconButton(
            icon: const Icon(Icons.language_rounded, color: Colors.white),
            tooltip: context.tr('switch_lang'),
            onPressed: () => appState?.toggleLang(),
          ),
          // Dark/Light Toggle
          IconButton(
            icon: Icon(
              isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              color: Colors.white,
            ),
            tooltip: context.tr('switch_theme'),
            onPressed: () => appState?.toggleTheme(),
          ),
          if (widget.currentUser.role == 'admin')
            IconButton(
              icon: const Icon(Icons.settings_rounded,
                  color: Colors.white),
              tooltip: context.tr('settings'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(currentUser: widget.currentUser),
                  ),
                );
                _loadData();
              },
            ),
          PopupMenuButton<int>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            onSelected: (v) async {
              if (v == 1) {
                final messenger = ScaffoldMessenger.of(context);
                final savedSuccessMsg = context.tr('saved_success');
                await _saveSettings();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(savedSuccessMsg),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
              if (v == 2) {
                _showBackupRestoreDialog();
              }
              if (v == 3) {
                _exportCSV();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 1,
                  child: Row(children: [
                    const Icon(Icons.save_rounded,
                        color: Color(0xFF27AE60), size: 20),
                    const SizedBox(width: 12),
                    Text(context.tr('save_changes')),
                  ])),
              PopupMenuItem(
                  value: 2,
                  child: Row(children: [
                    const Icon(Icons.sync_rounded,
                        color: Color(0xFF1F4E78), size: 20),
                    const SizedBox(width: 12),
                    Text(context.tr('backup_restore')),
                  ])),
              PopupMenuItem(
                  value: 3,
                  child: Row(children: [
                    const Icon(Icons.table_chart_rounded,
                        color: Color(0xFF27AE60), size: 20),
                    const SizedBox(width: 12),
                    Text(context.tr('export_csv')),
                  ])),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            tooltip: context.tr('logout'),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) => const LoginScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.currentUser.canEdit
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF1F4E78),
              onPressed: _showAddProjectDialog,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text(context.tr('new_project'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Tajawal')),
            )
          : null,
      body: Column(
        children: [
          // ---- Company Banner Header ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: isDark ? const Color(0xFF1A2633) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                    color: isDark ? const Color(0xFF2A3D52) : Colors.grey.shade200,
                    width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Company Logo
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F4E78).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: const Color(0xFF1F4E78).withValues(alpha: 0.15),
                            width: 1.5),
                      ),
                      child: _companyLogoBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(
                                _companyLogoBytes!,
                                fit: BoxFit.contain,
                              ),
                            )
                          : const Icon(
                              Icons.domain_rounded,
                              color: Color(0xFF1F4E78),
                              size: 28,
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.trDynamic(_companyName),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1F4E78),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.trDynamic(_companyAddress),
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (widget.currentUser.role == 'admin')
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: Color(0xFF1F4E78)),
                        tooltip: context.tr('company_settings'),
                        onPressed: _showCompanySettingsDialog,
                      ),
                  ],
                ),
              ),
            ),
          ),
          // ---- Global Stats Header ----
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1F4E78), Color(0xFF2980B9)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1F4E78).withValues(alpha: 0.25),
                  blurRadius: 16,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.tr('welcome')} ${widget.currentUser.username}',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.currentUser.role == 'admin'
                      ? context.tr('general_manager')
                      : widget.currentUser.role == 'editor'
                          ? context.tr('project_engineer')
                          : context.tr('external_consultant'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _statChip(Icons.folder_rounded,
                        '${_nonDeletedProjects.length}', context.tr('project')),
                    const SizedBox(width: 12),
                    _statChip(Icons.trending_up_rounded,
                        '${(_avgProgress * 100).toInt()}%', context.tr('avg_progress')),
                    const SizedBox(width: 12),
                    _statChip(
                        Icons.account_balance_wallet_rounded,
                        '${(_totalSpent / 1000).toStringAsFixed(0)}K',
                        context.tr('spent')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---- Project Tab Selector ----
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _tabButton('active', context.tr('active_projects'), Icons.play_arrow_rounded, isDark),
                  const SizedBox(width: 8),
                  _tabButton('completed', context.tr('completed_projects'), Icons.check_circle_rounded, isDark),
                  if (widget.currentUser.role == 'admin') ...[
                    const SizedBox(width: 8),
                    _tabButton('deleted', context.tr('deleted_projects'), Icons.delete_outline_rounded, isDark),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),

          // ---- Search + Filter ----
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: context.tr('search_project'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1A2633)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: isDark
                            ? const Color(0xFF2A3D52)
                            : Colors.grey.shade200),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _filterStatus,
                      items: statusFilters
                          .map((s) => DropdownMenuItem(
                              value: s['key'], child: Text(s['label']!, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _filterStatus = v);
                          _applyFilter();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ---- Projects Grid ----
          Expanded(
            child: _filteredProjects.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(
                          _allProjects.isEmpty
                              ? context.tr('no_projects_yet')
                              : context.tr('no_search_results'),
                          style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 300,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: _filteredProjects.length,
                    itemBuilder: (ctx, index) {
                      final project = _filteredProjects[index];
                      final allIdx =
                          _allProjects.indexOf(project);

                      return ProjectCard(
                        project: project,
                        canDelete: widget.currentUser.canDelete,
                        isDeletedTab: _projectTab == 'deleted',
                        isCompletedTab: _projectTab == 'completed',
                        onTap: () async {
                          if (_projectTab == 'deleted') {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(context.tr('insufficient_permission')),
                                backgroundColor: Colors.orange.shade700,
                              ),
                            );
                            return;
                          }
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProjectDashboard(
                                currentUser: widget.currentUser,
                                allProjects: _allProjects,
                                initialProjectIndex: allIdx,
                              ),
                            ),
                          );
                          await _loadData();
                        },
                        onToggleCompletion: () => _toggleProjectCompletion(allIdx, !project.isCompleted),
                        onRestore: () => _restoreProject(allIdx),
                        onPermanentlyDelete: () => showDialog(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(20)),
                            title: Text(context.tr('delete_permanently_q')),
                            content: Text(
                                context.tr('delete_permanently_confirm', arguments: {'projectName': context.trDynamic(project.name)})),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dCtx),
                                  child: Text(context.tr('cancel'))),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  Navigator.pop(dCtx);
                                  _permanentlyDeleteProject(allIdx);
                                },
                                child: Text(context.tr('delete')),
                              ),
                            ],
                          ),
                        ),
                        onDelete: () => showDialog(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(20)),
                            title: Text(context.tr('archive_project_q')),
                            content: Text(
                                context.tr('archive_project_confirm', arguments: {'projectName': context.trDynamic(project.name)})),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dCtx),
                                  child: Text(context.tr('cancel'))),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  Navigator.pop(dCtx);
                                  _deleteProject(allIdx);
                                },
                                child: Text(context.tr('delete')),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              context.tr('developed_by'),
              style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String value, String label) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white70, size: 16),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white60, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );

  Widget _tabButton(String tabKey, String label, IconData icon, bool isDark) {
    final isSelected = _projectTab == tabKey;
    final primaryColor = const Color(0xFF1F4E78);
    final activeBg = isSelected 
        ? primaryColor 
        : (isDark ? const Color(0xFF1A2633) : Colors.white);
    final activeFg = isSelected 
        ? Colors.white 
        : (isDark ? Colors.grey.shade300 : Colors.grey.shade700);
    final borderCol = isSelected 
        ? primaryColor 
        : (isDark ? const Color(0xFF2A3D52) : Colors.grey.shade300);

    return InkWell(
      onTap: () {
        setState(() {
          _projectTab = tabKey;
        });
        _applyFilter();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderCol, width: 1.5),
          boxShadow: isSelected ? [
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: activeFg, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: activeFg,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                fontFamily: 'Tajawal',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
