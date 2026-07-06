import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/models.dart';
import '../widgets/dxf_viewer.dart';
import '../services/data_service.dart';
import '../l10n/app_localizations.dart';
import '../main.dart';
import 'package:excel/excel.dart' as ex;
import 'package:shared_preferences/shared_preferences.dart';

class ProjectDashboard extends StatefulWidget {
  final AppUser currentUser;
  final List<ProjectData> allProjects;
  final int initialProjectIndex;

  const ProjectDashboard({
    super.key,
    required this.currentUser,
    required this.allProjects,
    required this.initialProjectIndex,
  });

  @override
  State<ProjectDashboard> createState() => _ProjectDashboardState();
}

class _ProjectDashboardState extends State<ProjectDashboard> {
  bool _isLoading = true;
  String _companyName = 'شركة الهندسة والمقاولات الحديثة';
  String _companyPhone = '0500000000';
  String _companyEmail = 'info@company.com';
  String _companyAddress = 'ص.ب 12345 - الجمهورية التركية';
  Uint8List? _companyLogoBytes;
  bool _archiveSortNewestFirst = true;
  late int _selectedProjectIndex;
  String? _selectedFolderDate;
  bool _isGanttView = false;
  final DataService _dataService = LocalDataService();

  final List<String> _statusOptionsKeys = [
    'green',
    'yellow',
    'red',
    'gray',
    'blue',
  ];

  @override
  void initState() {
    super.initState();
    _selectedProjectIndex = widget.initialProjectIndex;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _dataService.loadCompanySettings();
    setState(() {
      _companyName = settings['companyName'] ?? _companyName;
      _companyPhone = settings['companyPhone'] ?? _companyPhone;
      _companyEmail = settings['companyEmail'] ?? _companyEmail;
      _companyAddress = settings['companyAddress'] ?? _companyAddress;
      final logo = settings['companyLogo'];
      if (logo != null && logo.isNotEmpty) _companyLogoBytes = base64Decode(logo);
      _isLoading = false;
    });
  }

  Future<void> _saveAllData() async {
    await _dataService.saveProjects(widget.allProjects);
  }



  void _updateState(VoidCallback fn) {
    setState(fn);
    _saveAllData();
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

  Widget _buildAccessDeniedView(String sectionName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1D2633) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? const Color(0xFF2A3D52) : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFC0392B).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_person_rounded,
                size: 56,
                color: Color(0xFFC0392B),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.tr('access_restricted_title'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                fontFamily: 'Tajawal',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              '${context.tr('access_restricted_desc')} ($sectionName)',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 13,
                fontFamily: 'Tajawal',
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }



  // -------- Pick Attachments --------
  Future<void> _pickAdvancedFiles() async {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    try {
      final result = await fp.FilePicker.pickFiles(
        allowMultiple: true,
        withData: true,
        type: fp.FileType.custom,
        allowedExtensions: [
          'pdf', 'doc', 'docx', 'dwg', 'dxf',
          'jpg', 'jpeg', 'png', 'xlsx', 'xls',
        ],
      );
      if (result != null) {
        final p = widget.allProjects[_selectedProjectIndex];
        for (final file in result.files) {
          if (file.bytes != null) {
            _updateState(() {
              p.attachments
                  .add(AttachmentItem(
                name: file.name.split('.').first,
                extension: file.extension ?? 'bin',
                bytes: file.bytes!,
                date: DateTime.now(),
              ));
            });
            await _dataService.logAction(widget.currentUser.username, 'رفع ملف مرفق: "${file.name}" للمشروع "${p.name}"', 'Attachments', details: p.name);
          }
        }
      }
    } catch (e) {
      debugPrint('File pick error: $e');
    }
  }

  Future<void> _takeAttachmentPhoto() async {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.camera);
    if (img != null) {
      final bytes = await img.readAsBytes();
      final p = widget.allProjects[_selectedProjectIndex];
      final filename = 'صورة_ميدانية_${DateTime.now().millisecondsSinceEpoch}';
      _updateState(() {
        p.attachments.add(
          AttachmentItem(
            name: filename,
            extension: 'jpg',
            bytes: bytes,
            date: DateTime.now(),
          ),
        );
      });
      await _dataService.logAction(widget.currentUser.username, 'التقاط ورفع صورة مرفقة: "$filename.jpg" للمشروع "${p.name}"', 'Attachments', details: p.name);
    }
  }

  // -------- Dialogs --------

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: Colors.grey.shade600),
        prefixIcon: Icon(icon, color: const Color(0xFF1F4E78)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1F4E78), width: 1.5),
        ),
      ),
      style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14),
    );
  }

  Widget _buildDatePickerField({
    required String label,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: Colors.grey.shade600),
          prefixIcon: Icon(icon, color: const Color(0xFF1F4E78)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        child: Text(
          date != null ? DateFormat('yyyy/MM/dd').format(date) : '',
          style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14),
        ),
      ),
    );
  }

  void _showEditProjectDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final p = widget.allProjects[_selectedProjectIndex];

    // Parse Arabic and English parts from p.name
    String nameAr = '';
    String nameEn = '';
    if (p.name.contains('|')) {
      final parts = p.name.split('|');
      nameAr = parts[0].trim();
      nameEn = parts[1].trim();
    } else {
      nameAr = p.name;
    }

    // Parse manager
    String managerAr = '';
    String managerEn = '';
    if (p.manager.contains('|')) {
      final parts = p.manager.split('|');
      managerAr = parts[0].trim();
      managerEn = parts[1].trim();
    } else {
      managerAr = p.manager;
    }

    // Parse location
    String locationAr = '';
    String locationEn = '';
    if (p.location.contains('|')) {
      final parts = p.location.split('|');
      locationAr = parts[0].trim();
      locationEn = parts[1].trim();
    } else {
      locationAr = p.location;
    }

    final nameArCtrl = TextEditingController(text: nameAr);
    final nameEnCtrl = TextEditingController(text: nameEn);
    final managerArCtrl = TextEditingController(text: managerAr);
    final managerEnCtrl = TextEditingController(text: managerEn);
    final budgetCtrl =
        TextEditingController(text: p.budget.toStringAsFixed(0));
    final locationArCtrl = TextEditingController(text: locationAr);
    final locationEnCtrl = TextEditingController(text: locationEn);
    String selectedStatusKey = 'green';
    
    // Map existing status text to key
    if (p.status.contains('أصفر') || p.status.contains('Yellow')) selectedStatusKey = 'yellow';
    if (p.status.contains('أحمر') || p.status.contains('Red')) selectedStatusKey = 'red';
    if (p.status.contains('رمادي') || p.status.contains('Gray')) selectedStatusKey = 'gray';
    if (p.status.contains('أزرق') || p.status.contains('Blue')) selectedStatusKey = 'blue';

    String selectedCurrency = p.currency;
    DateTime? startDate = p.startDate;
    DateTime? endDate = p.endDate;
    bool isProjectCompleted = p.isCompleted;
    int activeTab = 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                    color: const Color(0xFF1F4E78),
                    child: Text(
                      context.tr('edit_project_details'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Tajawal',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  // Segmented Tab Bar
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4F8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSt(() => activeTab = 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: activeTab == 0 ? const Color(0xFFB3EBEF) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                context.tr('tab_general'),
                                style: TextStyle(
                                  color: activeTab == 0 ? const Color(0xFF1F4E78) : Colors.grey.shade600,
                                  fontWeight: activeTab == 0 ? FontWeight.bold : FontWeight.normal,
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSt(() => activeTab = 1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: activeTab == 1 ? const Color(0xFFB3EBEF) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                context.tr('tab_finance_team'),
                                style: TextStyle(
                                  color: activeTab == 1 ? const Color(0xFF1F4E78) : Colors.grey.shade600,
                                  fontWeight: activeTab == 1 ? FontWeight.bold : FontWeight.normal,
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSt(() => activeTab = 2),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: activeTab == 2 ? const Color(0xFFB3EBEF) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                context.tr('tab_schedule_status'),
                                style: TextStyle(
                                  color: activeTab == 2 ? const Color(0xFF1F4E78) : Colors.grey.shade600,
                                  fontWeight: activeTab == 2 ? FontWeight.bold : FontWeight.normal,
                                  fontFamily: 'Tajawal',
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tab Content Panel
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Builder(
                      builder: (context) {
                        if (activeTab == 0) {
                          // General Information
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTextField(
                                controller: nameArCtrl,
                                label: '${context.tr('project_name_req')} (العربية)',
                                icon: Icons.folder_open_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: nameEnCtrl,
                                label: 'Project Name (English)',
                                icon: Icons.folder_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: locationArCtrl,
                                label: '${context.tr('project_location')} (العربية)',
                                icon: Icons.location_on_outlined,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: locationEnCtrl,
                                label: 'Project Location (English)',
                                icon: Icons.location_on_rounded,
                              ),
                            ],
                          );
                        } else if (activeTab == 1) {
                          // Team & Finance
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTextField(
                                controller: managerArCtrl,
                                label: '${context.tr('manager_name')} (العربية)',
                                icon: Icons.person_outline_rounded,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: managerEnCtrl,
                                label: 'Project Engineer (English)',
                                icon: Icons.person_rounded,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: _buildTextField(
                                      controller: budgetCtrl,
                                      label: context.tr('total_budget_req'),
                                      icon: Icons.monetization_on_outlined,
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 1,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: selectedCurrency,
                                      decoration: InputDecoration(
                                        labelText: context.tr('currency'),
                                        labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: Colors.grey.shade600),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(color: Colors.grey.shade300),
                                        ),
                                      ),
                                      items: ['SAR', 'USD', 'EUR', 'AED', 'KWD', 'QAR']
                                          .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13))))
                                          .toList(),
                                      onChanged: (v) => setSt(() => selectedCurrency = v ?? 'USD'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        } else {
                          // Schedule & Status
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: selectedStatusKey,
                                decoration: InputDecoration(
                                  labelText: context.tr('project_status'),
                                  labelStyle: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: Colors.grey.shade600),
                                  prefixIcon: const Icon(Icons.analytics_rounded, color: Color(0xFF1F4E78)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                ),
                                isExpanded: true,
                                items: _statusOptionsKeys
                                    .map((k) => DropdownMenuItem(
                                        value: k,
                                        child: Text(context.tr(k),
                                            style: const TextStyle(fontSize: 13))))
                                    .toList(),
                                onChanged: (v) => setSt(() => selectedStatusKey = v ?? selectedStatusKey),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      context.tr('completed_status_label'),
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1F4E78),
                                      ),
                                    ),
                                    Switch(
                                      value: isProjectCompleted,
                                      activeThumbColor: const Color(0xFF1F4E78),
                                      activeTrackColor: const Color(0xFFB3EBEF),
                                      onChanged: (v) => setSt(() => isProjectCompleted = v),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildDatePickerField(
                                      label: context.tr('start_date'),
                                      date: startDate,
                                      icon: Icons.calendar_today_rounded,
                                      onTap: () async {
                                        final d = await showDatePicker(
                                          context: ctx,
                                          initialDate: startDate ?? DateTime.now(),
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime(2035),
                                        );
                                        if (d != null) setSt(() => startDate = d);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildDatePickerField(
                                      label: context.tr('end_date'),
                                      date: endDate,
                                      icon: Icons.event_available_rounded,
                                      onTap: () async {
                                        final d = await showDatePicker(
                                          context: ctx,
                                          initialDate: endDate ?? DateTime.now(),
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime(2035),
                                        );
                                        if (d != null) setSt(() => endDate = d);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Actions Buttons
                  Padding(
                    padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(
                            context.tr('cancel'),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1F4E78),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            elevation: 0,
                          ),
                          onPressed: () {
                            _updateState(() {
                              p.name = nameEnCtrl.text.isEmpty
                                  ? nameArCtrl.text.trim()
                                  : '${nameArCtrl.text.trim()} | ${nameEnCtrl.text.trim()}';
                              p.manager = managerEnCtrl.text.isEmpty
                                  ? managerArCtrl.text.trim()
                                  : '${managerArCtrl.text.trim()} | ${managerEnCtrl.text.trim()}';
                              p.budget = double.tryParse(budgetCtrl.text) ?? p.budget;
                              p.location = locationEnCtrl.text.isEmpty
                                  ? locationArCtrl.text.trim()
                                  : '${locationArCtrl.text.trim()} | ${locationEnCtrl.text.trim()}';
                              p.currency = selectedCurrency;
                              p.status = context.tr(selectedStatusKey); // Store localized text representation
                              p.startDate = startDate;
                              p.endDate = endDate;
                              p.isCompleted = isProjectCompleted;
                            });
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            context.tr('save_changes'),
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditFinanceDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final p = widget.allProjects[_selectedProjectIndex];
    final spentCtrl =
        TextEditingController(text: p.spent.toStringAsFixed(0));
    final descArCtrl = TextEditingController();
    final descEnCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('update_financial_status'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: descArCtrl,
            decoration: InputDecoration(
                labelText: '${context.tr('expense_desc_opt')} (العربية)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descEnCtrl,
            decoration: const InputDecoration(
                labelText: 'Expense Description (English) (Optional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: spentCtrl,
            decoration: InputDecoration(
                labelText: context.tr('total_current_spent')),
            keyboardType: TextInputType.number,
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              final newSpent =
                  double.tryParse(spentCtrl.text) ?? p.spent;
              final diff = newSpent - p.spent;
              _updateState(() {
                if (diff > 0) {
                  final descVal = descArCtrl.text.isEmpty && descEnCtrl.text.isEmpty
                      ? context.tr('update_expenses')
                      : descEnCtrl.text.isEmpty
                          ? descArCtrl.text.trim()
                          : '${descArCtrl.text.trim()} | ${descEnCtrl.text.trim()}';
                  p.expenseHistory.insert(
                    0,
                    ExpenseEntry(
                      description: descVal,
                      amount: diff,
                      date: DateTime.now(),
                    ),
                  );
                }
                p.spent = newSpent;
              });
              Navigator.pop(ctx);
              await _dataService.logAction(widget.currentUser.username, 'تحديث المصاريف للمشروع "${p.name}" بقيمة $newSpent (الفارق: $diff)', 'Finance', details: p.name);
            },
            child: Text(context.tr('save_changes')),
          ),
        ],
      ),
    );
  }

  void _showAddNoteDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final ctrlAr = TextEditingController();
    final ctrlEn = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('add_note')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrlAr,
              maxLines: 2,
              autofocus: true,
              decoration: InputDecoration(hintText: '${context.tr('write_note_hint')} (العربية) *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrlEn,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Write Note (English)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              if (ctrlAr.text.isNotEmpty) {
                final noteVal = ctrlEn.text.isEmpty
                    ? ctrlAr.text.trim()
                    : '${ctrlAr.text.trim()} | ${ctrlEn.text.trim()}';
                final p = widget.allProjects[_selectedProjectIndex];
                _updateState(() {
                  p.notes.add(noteVal);
                });
                Navigator.pop(ctx);
                await _dataService.logAction(widget.currentUser.username, 'إضافة ملاحظة جديدة في المشروع "${p.name}"', 'Notes', details: p.name);
              }
            },
            child: Text(context.tr('add')),
          ),
        ],
      ),
    );
  }

  void _showEditNoteDialog(int idx) {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final p = widget.allProjects[_selectedProjectIndex];
    
    // Parse Arabic and English parts from existing note
    String noteAr = '';
    String noteEn = '';
    final rawNote = p.notes[idx];
    if (rawNote.contains('|')) {
      final parts = rawNote.split('|');
      noteAr = parts[0].trim();
      noteEn = parts[1].trim();
    } else {
      noteAr = rawNote;
    }

    final ctrlAr = TextEditingController(text: noteAr);
    final ctrlEn = TextEditingController(text: noteEn);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('edit_note')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrlAr,
              maxLines: 2,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'الملاحظة (العربية) *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrlEn,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (English)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              if (ctrlAr.text.isNotEmpty) {
                _updateState(() {
                  p.notes[idx] = ctrlEn.text.isEmpty
                      ? ctrlAr.text.trim()
                      : '${ctrlAr.text.trim()} | ${ctrlEn.text.trim()}';
                });
                Navigator.pop(ctx);
                await _dataService.logAction(widget.currentUser.username, 'تعديل ملاحظة في المشروع "${p.name}"', 'Notes', details: p.name);
              }
            },
            child: Text(context.tr('save_changes')),
          ),
        ],
      ),
    );
  }



  Future<void> _exportTemplatesToExcel() async {
    try {
      final excel = ex.Excel.createExcel();
      final sheetName = excel.sheets.keys.first;
      final sheet = excel[sheetName];

      sheet.appendRow([
        ex.TextCellValue('Name in Arabic (الاسم بالعربية)'),
        ex.TextCellValue('Name in English (الاسم بالإنجليزية)'),
      ]);

      final List<String> defaultTemplates = [
        'أعمال الحفر والإحلال والموقع العام',
        'أساسات المبنى (صب القواعد الخرسانية)',
        'أعمدة وجدران القبو وعزل الرطوبة',
        'أعمال حدادة ونجارة سقف الدور الأرضي',
        'أعمال جدران وسقف الطابق الأول المرتفع',
        'تأسيس الشبكات الكهروميكانيكية (MEP)',
        'أعمال اللياسة والبطانة الداخلية',
        'عزل الأسطح والحمامات مائياً وحرارياً',
        'أعمال الأبواب والشبابيك والزجاج',
        'أعمال الكهرباء والإضاءة العامة',
        'أعمال السباكة والصرف الصحي',
      ];

      final templates = AppLocalizations.customDynamicTranslations.isEmpty
          ? defaultTemplates
          : AppLocalizations.customDynamicTranslations.keys.toList();

      for (final t in templates) {
        final enTranslation = AppLocalizations.customDynamicTranslations[t] ??
            AppLocalizations.of(context).translateDynamic(t);
        sheet.appendRow([
          ex.TextCellValue(t),
          ex.TextCellValue(enTranslation),
        ]);
      }

      final fileBytes = excel.save();
      if (fileBytes != null) {
        await Printing.sharePdf(
          bytes: Uint8List.fromList(fileBytes),
          filename: 'task_templates.xlsx',
        );
      }
    } catch (e) {
      debugPrint('Export templates excel error: $e');
    }
  }

  Future<void> _importTemplatesFromExcel() async {
    try {
      final result = await fp.FilePicker.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        final bytes = result.files.single.bytes!;
        final excel = ex.Excel.decodeBytes(bytes);
        final Map<String, String> customMap = {};

        for (final table in excel.tables.keys) {
          final sheet = excel.tables[table];
          if (sheet == null) continue;

          // Skip header row
          for (int rowIdx = 1; rowIdx < sheet.maxRows; rowIdx++) {
            final row = sheet.rows[rowIdx];
            if (row.isEmpty || row[0] == null) continue;

            final arVal = row[0]?.value;
            String arName = '';
            if (arVal is ex.TextCellValue) {
              arName = arVal.value.toString().trim();
            } else if (arVal != null) {
              arName = arVal.toString().trim();
            }
            if (arName.isEmpty) continue;

            final enVal = row.length > 1 ? row[1]?.value : null;
            String enName = '';
            if (enVal is ex.TextCellValue) {
              enName = enVal.value.toString().trim();
            } else if (enVal != null) {
              enName = enVal.toString().trim();
            }
            if (enName.isEmpty) {
              enName = arName; // Fallback
            }

            customMap[arName] = enName;
          }
        }

        if (customMap.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.tr('restore_failed')),
                backgroundColor: Colors.red.shade700,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }

        final prefs = await SharedPreferences.getInstance();
        final List<Map<String, String>> storageList = customMap.entries
            .map((e) => {'ar': e.key, 'en': e.value})
            .toList();
        await prefs.setString('custom_task_templates', jsonEncode(storageList));

        AppLocalizations.customDynamicTranslations = customMap;

        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.lang == 'ar'
                  ? 'تم استيراد قوالب المهام بنجاح'
                  : 'Templates imported successfully'),
              backgroundColor: Colors.green.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Import templates excel error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('restore_failed')),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAddTaskDialog() {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    
    final List<String> defaultTemplates = [
      'أعمال الحفر والإحلال والموقع العام',
      'أساسات المبنى (صب القواعد الخرسانية)',
      'أعمدة وجدران القبو وعزل الرطوبة',
      'أعمال حدادة ونجارة سقف الدور الأرضي',
      'أعمال جدران وسقف الطابق الأول المرتفع',
      'تأسيس الشبكات الكهروميكانيكية (MEP)',
      'أعمال اللياسة والبطانة الداخلية',
      'عزل الأسطح والحمامات مائياً وحرارياً',
      'أعمال الأبواب والشبابيك والزجاج',
      'أعمال الكهرباء والإضاءة العامة',
      'أعمال السباكة والصرف الصحي',
    ];
    
    final List<String> engTemplates = AppLocalizations.customDynamicTranslations.isEmpty
        ? defaultTemplates
        : AppLocalizations.customDynamicTranslations.keys.toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('add_eng_task'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        contentPadding:
            const EdgeInsets.only(top: 15, bottom: 10),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(context.tr('add_custom_task'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F4E78))),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddCustomTaskDialog();
                },
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.tr('predefined_templates'),
                        style: const TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () => _exportTemplatesToExcel(),
                          icon: const Icon(Icons.download_rounded, size: 16, color: Color(0xFF1F4E78)),
                          label: Text(
                            context.lang == 'ar' ? 'تصدير' : 'Export',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF1F4E78)),
                          ),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30)),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _importTemplatesFromExcel();
                          },
                          icon: const Icon(Icons.upload_rounded, size: 16, color: Color(0xFF27AE60)),
                          label: Text(
                            context.lang == 'ar' ? 'استيراد' : 'Import',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF27AE60)),
                          ),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ...engTemplates.map((t) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.add_task_rounded,
                        color: Color(0xFF8EA9DB), size: 20),
                    title: Text(context.trDynamic(t), style: const TextStyle(fontSize: 13)),
                    onTap: () async {
                      final p = widget.allProjects[_selectedProjectIndex];
                      _updateState(() {
                        p.tasks.add(ProjectTask(
                          name: t,
                          status: context.tr('not_started_yet'),
                          progress: 0.0,
                        ));
                      });
                      Navigator.pop(ctx);
                      await _dataService.logAction(
                          widget.currentUser.username,
                          'إضافة مهمة من القوالب: "$t" للمشروع "${p.name}"',
                          'Tasks',
                          details: p.name);
                    },
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
        ],
      ),
    );
  }

  void _showAddCustomTaskDialog() {
    final ctrlAr = TextEditingController();
    final ctrlEn = TextEditingController();
    final budgetCtrl = TextEditingController();
    final p = widget.allProjects[_selectedProjectIndex];
    final totalAllocated = p.tasks.fold(0.0, (sum, t) => sum + t.allocatedBudget);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('custom_task')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrlAr,
                autofocus: true,
                decoration: InputDecoration(labelText: '${context.tr('task_name')} (العربية) *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrlEn,
                decoration: const InputDecoration(labelText: 'Task Name (English)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الميزانية المخصصة (Allocated Budget)',
                  hintText: 'مثال: 5000',
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.2)),
                ),
                child: Text(
                  'الميزانية الإجمالية للمشروع: ${p.budget} ${p.currency}\n'
                  'الموزع على المهام حالياً: $totalAllocated ${p.currency}',
                  style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal', color: Colors.blueGrey, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              if (ctrlAr.text.isNotEmpty) {
                final nameVal = ctrlEn.text.isEmpty
                    ? ctrlAr.text.trim()
                    : '${ctrlAr.text.trim()} | ${ctrlEn.text.trim()}';
                final budgetVal = double.tryParse(budgetCtrl.text) ?? 0.0;
                _updateState(() {
                  p.tasks.add(ProjectTask(
                    name: nameVal,
                    status: context.tr('not_started_yet'),
                    progress: 0.0,
                    allocatedBudget: budgetVal,
                  ));
                });
                Navigator.pop(ctx);
                await _dataService.logAction(
                    widget.currentUser.username,
                    'إضافة مهمة مخصصة: "$nameVal" بميزانية $budgetVal للمشروع "${p.name}"',
                    'Tasks',
                    details: p.name);
              }
            },
            child: Text(context.tr('add')),
          ),
        ],
      ),
    );
  }

  void _showEditTaskDialog(int taskIdx) {
    if (!widget.currentUser.canEdit) {
      _showAccessDenied();
      return;
    }
    final p = widget.allProjects[_selectedProjectIndex];
    final task = p.tasks[taskIdx];

    // Parse Arabic and English parts from task.name
    String nameAr = '';
    String nameEn = '';
    if (task.name.contains('|')) {
      final parts = task.name.split('|');
      nameAr = parts[0].trim();
      nameEn = parts[1].trim();
    } else {
      nameAr = task.name;
    }

    // Parse assignedTo
    String assignedAr = '';
    String assignedEn = '';
    final rawAssigned = task.assignedTo ?? '';
    if (rawAssigned.contains('|')) {
      final parts = rawAssigned.split('|');
      assignedAr = parts[0].trim();
      assignedEn = parts[1].trim();
    } else {
      assignedAr = rawAssigned;
    }

    // Parse milestone
    String milestoneAr = '';
    String milestoneEn = '';
    final rawMilestone = task.milestone ?? '';
    if (rawMilestone.contains('|')) {
      final parts = rawMilestone.split('|');
      milestoneAr = parts[0].trim();
      milestoneEn = parts[1].trim();
    } else {
      milestoneAr = rawMilestone;
    }

    final nameArCtrl = TextEditingController(text: nameAr);
    final nameEnCtrl = TextEditingController(text: nameEn);
    final assignedArCtrl = TextEditingController(text: assignedAr);
    final assignedEnCtrl = TextEditingController(text: assignedEn);
    final milestoneArCtrl = TextEditingController(text: milestoneAr);
    final milestoneEnCtrl = TextEditingController(text: milestoneEn);
    final budgetCtrl = TextEditingController(text: task.allocatedBudget > 0 ? task.allocatedBudget.toString() : '');
    DateTime? start = task.startDate;
    DateTime? end = task.endDate;
    DateTime? due = task.dueDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('edit_task')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nameArCtrl,
                decoration:
                    InputDecoration(labelText: '${context.tr('task_name')} (العربية) *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameEnCtrl,
                decoration:
                    const InputDecoration(labelText: 'Task Name (English)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: assignedArCtrl,
                decoration:
                    InputDecoration(labelText: '${context.tr('assigned_to')} (العربية)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: assignedEnCtrl,
                decoration:
                    const InputDecoration(labelText: 'Assigned Engineer (English)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: milestoneArCtrl,
                decoration:
                    InputDecoration(labelText: '${context.tr('milestone')} (العربية)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: milestoneEnCtrl,
                decoration:
                    const InputDecoration(labelText: 'Milestone / Phase (English)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الميزانية المخصصة للمهمة (Allocated Budget)'),
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setStDialog) {
                  final totalAllocatedExceptThis = p.tasks
                      .where((t) => t != task)
                      .fold(0.0, (sum, t) => sum + t.allocatedBudget);
                  
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      'الميزانية الإجمالية للمشروع: ${p.budget} ${p.currency}\n'
                      'الموزع على المهام الأخرى: $totalAllocatedExceptThis ${p.currency}',
                      style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal', color: Colors.blueGrey, fontWeight: FontWeight.bold),
                    ),
                  );
                }
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded, size: 14),
                    label: Text(
                      start != null
                          ? DateFormat('yyyy/MM/dd').format(start!)
                          : context.tr('start_date'),
                      style: const TextStyle(fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: start ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (d != null) setSt(() => start = d);
                    },
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.stop_rounded, size: 14),
                    label: Text(
                      end != null
                          ? DateFormat('yyyy/MM/dd').format(end!)
                          : context.tr('end_date'),
                      style: const TextStyle(fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: end ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (d != null) setSt(() => end = d);
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.event_note_rounded, size: 14),
                  label: Text(
                    due != null
                        ? DateFormat('yyyy/MM/dd').format(due!)
                        : context.tr('due_date'),
                    style: const TextStyle(fontSize: 11),
                  ),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: due ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d != null) setSt(() => due = d);
                  },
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
                if (nameArCtrl.text.isNotEmpty) {
                  final oldName = task.name;
                  final budgetVal = double.tryParse(budgetCtrl.text) ?? 0.0;
                  _updateState(() {
                    task.name = nameEnCtrl.text.isEmpty
                        ? nameArCtrl.text.trim()
                        : '${nameArCtrl.text.trim()} | ${nameEnCtrl.text.trim()}';
                    task.assignedTo = assignedArCtrl.text.isEmpty && assignedEnCtrl.text.isEmpty
                        ? null
                        : assignedEnCtrl.text.isEmpty
                            ? assignedArCtrl.text.trim()
                            : '${assignedArCtrl.text.trim()} | ${assignedEnCtrl.text.trim()}';
                    task.milestone = milestoneArCtrl.text.isEmpty && milestoneEnCtrl.text.isEmpty
                        ? null
                        : milestoneEnCtrl.text.isEmpty
                            ? milestoneArCtrl.text.trim()
                            : '${milestoneArCtrl.text.trim()} | ${milestoneEnCtrl.text.trim()}';
                    task.startDate = start;
                    task.endDate = end;
                    task.dueDate = due;
                    task.allocatedBudget = budgetVal;
                  });
                  Navigator.pop(ctx);
                  await _dataService.logAction(
                      widget.currentUser.username,
                      'تعديل تفاصيل المهمة: "$oldName" للمشروع "${p.name}"',
                      'Tasks',
                      details: 'الاسم الجديد: ${task.name} بميزانية مخصصة $budgetVal');
                }
              },
              child: Text(context.tr('save_changes')),
            ),
          ],
        ),
      ),
    );
  }



  void _showAttachmentPreview(AttachmentItem item) {
    final p = widget.allProjects[_selectedProjectIndex];
    final idx = p.attachments.indexOf(item);
    if (idx == -1) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 20, vertical: 14),
          decoration: const BoxDecoration(
            color: Color(0xFF1F4E78),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Row(children: [
            Expanded(
              child: Text(item.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                  overflow: TextOverflow.ellipsis),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded,
                  color: Colors.white70),
              onPressed: () => Navigator.pop(ctx),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ]),
        ),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (['jpg', 'jpeg', 'png']
              .contains(item.extension.toLowerCase()))
            SizedBox(
              height: 240,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(item.bytes, fit: BoxFit.contain),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1F4E78).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                Icon(
                  item.extension.toLowerCase().contains('dwg') ||
                          item.extension.toLowerCase().contains('dxf')
                      ? Icons.architecture_rounded
                      : item.extension.toLowerCase() == 'pdf'
                          ? Icons.picture_as_pdf_rounded
                          : Icons.description_rounded,
                  size: 64,
                  color: const Color(0xFF1F4E78),
                ),
                const SizedBox(height: 12),
                Text('.${item.extension.toUpperCase()}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '${(item.bytes.lengthInBytes / 1024).toStringAsFixed(1)} KB',
                  style:
                      const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                if (item.extension.toLowerCase() == 'dwg')
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Text(
                      context.tr('dwg_convert_warning'),
                      style: const TextStyle(color: Colors.red, fontSize: 10, fontFamily: 'Tajawal'),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (item.extension.toLowerCase() == 'dxf')
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F4E78)),
                  onPressed: () {
                    final p = widget.allProjects[_selectedProjectIndex];
                    final dxfText = utf8.decode(item.bytes, allowMalformed: true);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CadViewerPage(
                          dxfText: dxfText,
                          title: item.name,
                          initialPins: p.cadPins,
                          projectTasks: p.tasks,
                          onSave: (updatedDxfText, updatedPins) async {
                            _updateState(() {
                              final idx = p.attachments.indexOf(item);
                              if (idx != -1) {
                                p.attachments[idx] = AttachmentItem(
                                  name: item.name,
                                  extension: item.extension,
                                  bytes: Uint8List.fromList(utf8.encode(updatedDxfText)),
                                  date: item.date,
                                );
                              }
                              p.cadPins = updatedPins;
                            });
                            await _dataService.logAction(
                                widget.currentUser.username,
                                'تعديل وتحديث مخطط CAD: "${item.name}" للمشروع "${p.name}"',
                                'Attachments',
                                details: p.name);
                          },
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.architecture_rounded,
                      color: Colors.white, size: 16),
                  label: Text(context.tr('preview_cad'),
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A085)),
                onPressed: () async => await Printing.sharePdf(
                  bytes: item.bytes,
                  filename: '${item.name}.${item.extension}',
                ),
                icon: const Icon(Icons.share_rounded,
                    color: Colors.white, size: 16),
                label: Text(context.tr('share'),
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
              if (item.extension.toLowerCase() == 'pdf')
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700),
                  onPressed: () async {
                    await Printing.layoutPdf(
                      onLayout: (_) => item.bytes,
                      name: item.name,
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded,
                      color: Colors.white, size: 16),
                  label: Text(context.tr('preview_pdf'),
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              if (widget.currentUser.attachmentsEdit)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF39C12)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showRenameFileDialog(item);
                  },
                  icon: const Icon(Icons.drive_file_rename_outline_rounded,
                      color: Colors.white, size: 16),
                  label: Text(context.tr('rename_file'),
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              if (widget.currentUser.attachmentsEdit && ['jpg', 'jpeg', 'png'].contains(item.extension.toLowerCase()))
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F4E78)),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final annotatedBytes = await Navigator.push<Uint8List?>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ImageMarkupEditor(imageBytes: item.bytes),
                      ),
                    );
                    if (annotatedBytes != null) {
                      _updateState(() {
                        widget.allProjects[_selectedProjectIndex].attachments[idx] = AttachmentItem(
                          name: '${item.name}_markup',
                          extension: 'png',
                          bytes: annotatedBytes,
                          date: item.date,
                        );
                      });
                    }
                  },
                  icon: const Icon(Icons.edit_rounded,
                      color: Colors.white, size: 16),
                  label: Text(context.tr('image_markup'),
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              if (widget.currentUser.attachmentsDelete)
                TextButton.icon(
                  style:
                      TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: () async {
                    final deletedName = item.name;
                    _updateState(() {
                      widget.allProjects[_selectedProjectIndex].attachments
                          .removeAt(idx);
                    });
                    // If the selected folder becomes empty, go back to folder list
                    final folderFiles = p.attachments.where((file) => DateFormat('yyyy/MM/dd').format(file.date) == _selectedFolderDate).toList();
                    if (folderFiles.isEmpty) {
                      setState(() {
                        _selectedFolderDate = null;
                      });
                    }
                    Navigator.pop(ctx);
                    await _dataService.logAction(
                        widget.currentUser.username,
                        'حذف ملف مرفق: "$deletedName.${item.extension}" من المشروع "${p.name}"',
                        'Attachments',
                        details: p.name);
                  },
                  icon: const Icon(Icons.delete_forever_rounded, size: 16),
                  label: Text(context.tr('delete'), style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ]),
      ),
    );
  }

  void _showRenameFileDialog(AttachmentItem item) {
    final p = widget.allProjects[_selectedProjectIndex];
    final ctrl = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(context.tr('rename_file')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.tr('new_name'),
            hintText: context.tr('new_name'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final newName = ctrl.text.trim();
              if (newName.isNotEmpty) {
                final originalIndex = p.attachments.indexOf(item);
                if (originalIndex != -1) {
                  _updateState(() {
                    p.attachments[originalIndex] = AttachmentItem(
                      name: newName,
                      extension: item.extension,
                      bytes: item.bytes,
                      date: item.date,
                    );
                  });
                }
                Navigator.pop(ctx);
                await _dataService.logAction(
                    widget.currentUser.username,
                    'تغيير اسم ملف مرفق من "${item.name}" إلى "$newName" للمشروع "${p.name}"',
                    'Attachments',
                    details: p.name);
              }
            },
            child: Text(context.tr('rename')),
          ),
        ],
      ),
    );
  }





  // -------- Generate & Archive PDF --------
  Future<void> _exportAndArchivePdf() async {
    final messenger = ScaffoldMessenger.of(context);
    final successMsg = context.tr('report_archived_success');
    final companyAddressTranslated = context.trDynamic(_companyAddress);
    final p = widget.allProjects[_selectedProjectIndex];
    final appState = context.findAncestorStateOfType<EngineeringReportAppState>();
    final currentLang = appState?.lang ?? 'ar';

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final sameDayAttachments = p.attachments.where((att) {
      return DateFormat('yyyy-MM-dd').format(att.date) == todayStr;
    }).toList();

    try {
      final pdf = pw.Document();
      
      // Load Tajawal font from local assets to avoid internet dependency issues
      final fontData = await rootBundle.load('fonts/Tajawal-Regular.ttf');
      final arabicFont = pw.Font.ttf(fontData);

      final fontDataBold = await rootBundle.load('fonts/Tajawal-Bold.ttf');
      final arabicFontBold = pw.Font.ttf(fontDataBold);
      
      final pdfPrimary = PdfColor.fromHex('#1F4E78');

      // Helper function for legend rows
      pw.Widget pdfLegendRow(String text, PdfColor color) {
        return pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Container(
              width: 8,
              height: 8,
              decoration: pw.BoxDecoration(
                color: color,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Text(text, style: pw.TextStyle(font: arabicFont, fontSize: 10)),
          ],
        );
      }

      // Page theme with outer border
      final borderTheme = pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36), // content padding
        buildBackground: (pw.Context ctx) {
          final canvas = ctx.canvas;
          const width = 595.27; // PdfPageFormat.a4.width
          const height = 841.89; // PdfPageFormat.a4.height
          
          canvas.saveContext();
          canvas.setStrokeColor(PdfColor.fromHex('#1F4E78'));
          canvas.setLineWidth(2.0);
          canvas.drawRRect(16, 16, width - 32, height - 32, 16, 16);
          canvas.strokePath();
          canvas.restoreContext();
          
          return pw.SizedBox();
        },
      );

      pdf.addPage(
        pw.MultiPage(
          pageTheme: borderTheme,
          build: (pw.Context ctx) => [
            pw.Directionality(
              textDirection: currentLang == 'ar'
                  ? pw.TextDirection.rtl
                  : pw.TextDirection.ltr,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header section
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      // Left logo
                      _companyLogoBytes != null
                          ? pw.Image(pw.MemoryImage(_companyLogoBytes!),
                              width: 90, height: 65, fit: pw.BoxFit.contain)
                          : pw.Row(
                              children: [
                                pw.Container(
                                  width: 48,
                                  height: 48,
                                  decoration: pw.BoxDecoration(
                                    color: PdfColor.fromHex('#C0392B'),
                                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                                  ),
                                  padding: const pw.EdgeInsets.all(6),
                                  child: pw.CustomPaint(
                                    size: const PdfPoint(36, 36),
                                    painter: (PdfGraphics canvas, PdfPoint size) {
                                      canvas.setFillColor(PdfColors.white);
                                      canvas.moveTo(18, 33);
                                      canvas.lineTo(4.5, 16.5);
                                      canvas.lineTo(31.5, 16.5);
                                      canvas.closePath();
                                      canvas.fillPath();
                                      canvas.drawRect(7.5, 3, 21, 13.5);
                                      canvas.setFillColor(PdfColors.white);
                                      canvas.fillPath();
                                      canvas.drawRect(15, 3, 6, 7.5);
                                      canvas.setFillColor(PdfColor.fromHex('#C0392B'));
                                      canvas.fillPath();
                                    },
                                  ),
                                ),
                                pw.SizedBox(width: 8),
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  mainAxisAlignment: pw.MainAxisAlignment.center,
                                  children: [
                                    pw.Text('BİR', style: pw.TextStyle(font: arabicFontBold, fontSize: 11, color: PdfColors.black, lineSpacing: 1.0)),
                                    pw.Text('KALEM', style: pw.TextStyle(font: arabicFontBold, fontSize: 11, color: PdfColors.black, lineSpacing: 1.0)),
                                    pw.Text('MİMARLIK', style: pw.TextStyle(font: arabicFont, fontSize: 8, color: PdfColors.grey700, lineSpacing: 1.0)),
                                  ],
                                ),
                              ],
                            ),
                      // Right company details
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            context.trDynamic(_companyName),
                            style: pw.TextStyle(font: arabicFontBold, fontSize: 16, color: pdfPrimary),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            companyAddressTranslated,
                            style: pw.TextStyle(font: arabicFont, fontSize: 8, color: PdfColors.grey700),
                          ),
                          pw.Text(
                            'Phone: $_companyPhone | $_companyEmail',
                            style: pw.TextStyle(font: arabicFont, fontSize: 8, color: PdfColors.grey700),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Divider(color: PdfColors.grey300, thickness: 1.0),
                  pw.SizedBox(height: 12),
                  pw.Center(
                    child: pw.Text(context.tr('report_title_pdf'),
                        style: pw.TextStyle(
                            font: arabicFontBold,
                            fontSize: 18,
                            color: PdfColors.black)),
                  ),
                  pw.SizedBox(height: 16),

                  // Section 1: Basic Project Info
                  _pdfSection(context.tr('basic_data_section'), arabicFontBold, pdfPrimary),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('${context.tr('project')}: ${context.trDynamic(p.name)}',
                          style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                      pw.Text('${context.tr('manager_name')}: ${context.trDynamic(p.manager)}',
                          style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('${context.tr('project_status')}: ${context.trDynamic(p.status)}',
                      style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                  if (p.location.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text('${context.tr('project_location')}: ${context.trDynamic(p.location)}',
                        style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                  ],
                  pw.SizedBox(height: 16),

                  // Section 2: Financial Status
                  _pdfSection(context.tr('financial_status_section'), arabicFontBold, pdfPrimary),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                          '${context.tr('approved_budget')}: ${NumberFormat('#,##0.00', 'en_US').format(p.budget)} ${p.currency}',
                          style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                      pw.Text(
                          '${context.tr('total_expenses')}: ${NumberFormat('#,##0.00', 'en_US').format(p.spent)} ${p.currency}',
                          style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                      pw.Text(
                          '${context.tr('remaining_balance')}: ${NumberFormat('#,##0.00', 'en_US').format(p.remaining)} ${p.currency}',
                          style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                    ],
                  ),
                  pw.SizedBox(height: 16),

                  // Section 3: Engineering Tasks Progress
                  _pdfSection(context.tr('engineering_tasks_section'), arabicFontBold, pdfPrimary),
                  pw.SizedBox(height: 8),
                  
                  // Statistics & Pie chart box
                  pw.Container(
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey50,
                      border: pw.Border.all(color: PdfColors.grey200, width: 1.0),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '${context.tr('total_progress')}: ${(p.totalProgress * 100).toInt()}%',
                                style: pw.TextStyle(font: arabicFontBold, fontSize: 13, color: pdfPrimary),
                              ),
                              pw.SizedBox(height: 8),
                              pdfLegendRow('${context.tr('completed_tasks_count')}: ${p.completedTasks}', PdfColor.fromHex('#27AE60')),
                              pw.SizedBox(height: 4),
                              pdfLegendRow('${context.tr('in_progress_tasks_count')}: ${p.inProgressTasks}', PdfColor.fromHex('#F39C12')),
                              pw.SizedBox(height: 4),
                              pdfLegendRow('${context.tr('not_started_tasks_count')}: ${p.notStartedTasks}', PdfColors.grey300),
                            ],
                          ),
                        ),
                        pw.Container(
                          width: 64,
                          height: 64,
                          child: pw.CustomPaint(
                            size: const PdfPoint(64, 64),
                            painter: (PdfGraphics canvas, PdfPoint size) {
                              final cx = size.x / 2;
                              final cy = size.y / 2;
                              final r = size.x / 2 - 2;
                              final total = p.tasks.length;
                              if (total == 0) {
                                canvas.setFillColor(PdfColors.grey300);
                                canvas.drawEllipse(cx, cy, r, r);
                                canvas.fillPath();
                              } else {
                                final double completedRatio = p.completedTasks / total;
                                final double inProgressRatio = p.inProgressTasks / total;
                                final double notStartedRatio = p.notStartedTasks / total;

                                double currentAngle = -1.570796; // -pi/2

                                void drawWedge(double ratio, PdfColor color) {
                                  if (ratio <= 0) return;
                                  if (ratio >= 0.999) {
                                    canvas.setFillColor(color);
                                    canvas.drawEllipse(cx, cy, r, r);
                                    canvas.fillPath();
                                    return;
                                  }
                                  final sweep = ratio * 2 * math.pi;
                                  final x1 = cx + r * math.cos(currentAngle);
                                  final y1 = cy + r * math.sin(currentAngle);
                                  final x2 = cx + r * math.cos(currentAngle + sweep);
                                  final y2 = cy + r * math.sin(currentAngle + sweep);

                                  canvas.moveTo(cx, cy);
                                  canvas.lineTo(x1, y1);
                                  canvas.bezierArc(x1, y1, r, r, x2, y2, large: sweep > math.pi, sweep: true);
                                  canvas.lineTo(cx, cy);
                                  canvas.setFillColor(color);
                                  canvas.fillPath();
                                  currentAngle += sweep;
                                }

                                drawWedge(completedRatio, PdfColor.fromHex('#27AE60'));
                                drawWedge(completedRatio + inProgressRatio > 0.999 && completedRatio <= 0.001 ? inProgressRatio : inProgressRatio, PdfColor.fromHex('#F39C12'));
                                drawWedge(notStartedRatio, PdfColors.grey300);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 12),

                  // Tasks table
                  if (p.tasks.isNotEmpty)
                    pw.TableHelper.fromTextArray(
                      border: const pw.TableBorder(
                        top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                        bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                        left: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                        right: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                        horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                        verticalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                      ),
                      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
                      headerStyle: pw.TextStyle(
                          font: arabicFontBold,
                          fontSize: 10,
                          color: pdfPrimary),
                      cellStyle: pw.TextStyle(font: arabicFont, fontSize: 9),
                      cellAlignment: currentLang == 'ar' ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
                      columnWidths: const {
                        0: pw.FlexColumnWidth(3),
                        1: pw.FlexColumnWidth(1.5),
                        2: pw.FlexColumnWidth(1),
                      },
                      headers: [
                        context.tr('task_name_report_header'),
                        context.tr('task_status_report_header'),
                        context.tr('task_progress_report_header'),
                      ],
                      data: p.tasks.map((t) => [
                            context.trDynamic(t.name),
                            context.trDynamic(t.status),
                            '${(t.progress * 100).toInt()}%',
                          ]).toList(),
                    )
                  else
                    pw.Text(context.tr('no_tasks_recorded'),
                        style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                  pw.SizedBox(height: 16),

                  // Section 4: Notes
                  _pdfSection(context.tr('notes_section'), arabicFontBold, pdfPrimary),
                  pw.SizedBox(height: 8),
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey50,
                      border: pw.Border.all(color: PdfColors.grey200, width: 1.0),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: p.notes.isEmpty
                          ? [
                              pw.Text(context.tr('no_notes_recorded'),
                                  style: pw.TextStyle(font: arabicFont, fontSize: 11))
                            ]
                          : p.notes
                              .map((n) => pw.Padding(
                                    padding: const pw.EdgeInsets.only(bottom: 5),
                                    child: pw.Row(
                                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                                      children: [
                                        pw.Text('• ',
                                            style: pw.TextStyle(
                                                font: arabicFontBold,
                                                fontSize: 12,
                                                color: pdfPrimary)),
                                        pw.Expanded(
                                          child: pw.Text(context.trDynamic(n),
                                              style: pw.TextStyle(
                                                  font: arabicFont,
                                                  fontSize: 10,
                                                  lineSpacing: 1.3)),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                    ),
                  ),
                  if (sameDayAttachments.isNotEmpty) ...[
                    pw.SizedBox(height: 16),
                    _pdfSection('${context.tr('attachments')}:', arabicFontBold, pdfPrimary),
                    pw.SizedBox(height: 8),
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey50,
                        border: pw.Border.all(color: PdfColors.grey200, width: 1.0),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: sameDayAttachments.map((att) {
                          return pw.Padding(
                            padding: const pw.EdgeInsets.only(bottom: 4),
                            child: pw.Row(
                              children: [
                                pw.Text('📎 ', style: pw.TextStyle(font: arabicFont, fontSize: 10)),
                                pw.Text(
                                  '${att.name}.${att.extension.toUpperCase()}',
                                  style: pw.TextStyle(font: arabicFont, fontSize: 10),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 16),
                  pw.Divider(color: PdfColors.grey400, thickness: 0.5),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                          '${context.tr('report_date')} ${DateFormat('dd-MM-yyyy').format(DateTime.now())}',
                          style: pw.TextStyle(
                              font: arabicFont,
                              fontSize: 9,
                              color: PdfColors.grey600)),
                      pw.Text(context.tr('approved_by_pm'),
                          style: pw.TextStyle(
                              font: arabicFontBold,
                              fontSize: 10,
                              color: pdfPrimary)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );



      final pdfBytes = await pdf.save();
      _updateState(() {
        p.archives.insert(
          0,
          ReportArchive(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            projectName: p.name,
            date: DateTime.now(),
            pdfBytes: pdfBytes,
          ),
        );
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(successMsg),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      await _dataService.logAction(
          widget.currentUser.username,
          'توليد وأرشفة تقرير PDF للمشروع "${p.name}"',
          'Archive',
          details: p.name);
      await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes);
    } catch (e) {
      debugPrint('PDF Generation Error: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  pw.Widget _pdfSection(
          String title, pw.Font bold, PdfColor color) =>
      pw.Text(title,
          style:
              pw.TextStyle(font: bold, fontSize: 13, color: color));

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF1F4E78))));
    }

    final p = widget.allProjects[_selectedProjectIndex];
    final archives = List<ReportArchive>.from(p.archives)
      ..sort((a, b) => _archiveSortNewestFirst
          ? b.date.compareTo(a.date)
          : a.date.compareTo(b.date));

    final copyright = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(
          context.tr('developed_by'),
          style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.bold),
        ),
      ),
    );

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(children: [
            if (_companyLogoBytes != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(_companyLogoBytes!,
                      width: 36, height: 28, fit: BoxFit.contain),
                ),
              ),
            Expanded(
              child: Text(context.trDynamic(p.name),
                  style: const TextStyle(
                      fontSize: 15, overflow: TextOverflow.ellipsis)),
            ),
          ]),
          actions: [
            if (widget.currentUser.summaryEdit)
              IconButton(
                icon: const Icon(Icons.edit_note_rounded,
                    color: Colors.white),
                tooltip: context.tr('edit_project'),
                onPressed: _showEditProjectDialog,
              ),
          ],
          bottom: TabBar(
            indicatorColor: Colors.amberAccent,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'Tajawal',
                fontSize: 12),
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: const Icon(Icons.dashboard_rounded, size: 18), text: context.tr('summary')),
              Tab(icon: const Icon(Icons.engineering_rounded, size: 18), text: context.tr('tasks')),
              Tab(icon: const Icon(Icons.account_balance_wallet_rounded, size: 18), text: context.tr('finance')),
              Tab(icon: const Icon(Icons.attach_file_rounded, size: 18), text: context.tr('attachments')),
              Tab(icon: const Icon(Icons.folder_shared_rounded, size: 18), text: context.tr('archive')),
            ],
          ),
        ),
        body: TabBarView(children: [
          _buildSummaryTab(p, copyright),
          _buildTasksTab(p, copyright),
          _buildFinanceTab(p, copyright),
          _buildAttachmentsTab(p, copyright),
          _buildArchiveTab(archives, copyright),
        ]),
      ),
    );
  }

  // ============================================================
  // TAB BUILDERS
  // ============================================================

  Widget _buildSummaryTab(ProjectData p, Widget copyright) {
    if (!widget.currentUser.summaryRead) {
      return _buildAccessDeniedView(context.tr('summary'));
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      children: [
        if (p.isOverdue)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.red.shade900.withValues(alpha: 0.85), Colors.red.shade700.withValues(alpha: 0.9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.shade900.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('overdue_alert'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${context.tr('timeline')}: ${p.startDate != null ? DateFormat('yyyy/MM/dd').format(p.startDate!) : '---'} → ${p.endDate != null ? DateFormat('yyyy/MM/dd').format(p.endDate!) : '---'}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (p.isNearingDeadline)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade800.withValues(alpha: 0.85), Colors.orange.shade600.withValues(alpha: 0.9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.shade900.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.alarm_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('nearing_deadline_alert'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${context.tr('days_remaining_text', arguments: {'days': p.daysRemaining.toString()})} | ${context.tr('timeline')}: ${p.endDate != null ? DateFormat('yyyy/MM/dd').format(p.endDate!) : '---'}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        _infoCard(context.tr('executing_company'), context.trDynamic(_companyName),
            Icons.domain_rounded, const Color(0xFF1F4E78)),
        _infoCard(context.tr('manager_name'), context.trDynamic(p.manager),
            Icons.person_pin_rounded, const Color(0xFFD35400)),
        _infoCard(
          context.tr('general_status'),
          context.trDynamic(p.status),
          (p.status.contains('أخضر') || p.status.contains('Green'))
              ? Icons.check_circle_rounded
              : (p.status.contains('أحمر') || p.status.contains('Red'))
                  ? Icons.cancel_rounded
                  : (p.status.contains('أصفر') || p.status.contains('Yellow'))
                      ? Icons.warning_rounded
                      : Icons.info_rounded,
          p.statusColor,
        ),

        // Duration card
        if (p.startDate != null || p.endDate != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E44AD).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.calendar_month_rounded,
                      color: Color(0xFF8E44AD), size: 24),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('timeline'),
                        style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      '${p.startDate != null ? DateFormat('yyyy/MM/dd').format(p.startDate!) : '---'}'
                      '  →  '
                      '${p.endDate != null ? DateFormat('yyyy/MM/dd').format(p.endDate!) : '---'}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ]),
            ),
          ),

        // Location card
        if (p.location.isNotEmpty)
          Card(
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: Colors.green, size: 24),
              ),
              title: Text(context.tr('geo_location'),
                  style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              subtitle: Text(context.trDynamic(p.location),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold)),
              trailing: IconButton(
                icon: const Icon(Icons.open_in_new_rounded,
                    color: Color(0xFF1F4E78)),
                tooltip: context.tr('open_in_map'),
                onPressed: () async {
                  final uri = Uri.parse(
                      'https://maps.google.com/?q=${Uri.encodeComponent(p.location)}');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri,
                        mode: LaunchMode.externalApplication);
                  }
                },
              ),
            ),
          ),

        // Notes card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2980B9)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.speaker_notes_rounded,
                            color: Color(0xFF2980B9), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(context.tr('notes_recommendations'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                    ]),
                    if (widget.currentUser.summaryAdd)
                      IconButton(
                        icon: const Icon(Icons.add_circle_rounded,
                            color: Color(0xFF2980B9)),
                        onPressed: _showAddNoteDialog,
                      ),
                  ],
                ),
                const Divider(height: 20),
                if (p.notes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(context.tr('no_notes_recorded'),
                          style: TextStyle(color: Colors.grey.shade400)),
                    ),
                  ),
                ...p.notes.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF2980B9),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(context.trDynamic(e.value),
                                  style: const TextStyle(
                                      fontSize: 14, height: 1.5)),
                            ),
                            if (widget.currentUser.summaryEdit || widget.currentUser.summaryDelete) ...[
                              if (widget.currentUser.summaryEdit)
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded,
                                      size: 16, color: Colors.grey),
                                  onPressed: () =>
                                      _showEditNoteDialog(e.key),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              if (widget.currentUser.summaryEdit && widget.currentUser.summaryDelete)
                                const SizedBox(width: 8),
                              if (widget.currentUser.summaryDelete)
                                IconButton(
                                  icon: const Icon(Icons.delete_rounded,
                                      size: 16, color: Colors.red),
                                  onPressed: () async {
                                    final noteText = p.notes[e.key];
                                    _updateState(
                                        () => p.notes.removeAt(e.key));
                                    await _dataService.logAction(
                                        widget.currentUser.username,
                                        'حذف ملاحظة من المشروع "${p.name}"',
                                        'Notes',
                                        details: noteText);
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                            ],
                          ]),
                     )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),

        if (widget.currentUser.archiveAdd)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1F4E78),
              padding:
                  const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _exportAndArchivePdf,
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: Text(context.tr('generate_and_archive'),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        copyright,
      ],
    );
  }

  Widget _buildTasksTab(ProjectData p, Widget copyright) {
    if (!widget.currentUser.tasksRead) {
      return _buildAccessDeniedView(context.tr('tasks'));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.currentUser.tasksAdd
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF1F4E78),
              onPressed: _showAddTaskDialog,
              icon: const Icon(Icons.add_task_rounded,
                  color: Colors.white),
              label: Text(context.tr('add_task'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Tajawal')),
            )
          : null,
      body: Column(
        children: [
          // ---- View Toggle (Checklist vs Gantt) ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'عرض المهام:',
                  style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                ),
                ToggleButtons(
                  borderRadius: BorderRadius.circular(12),
                  constraints: const BoxConstraints(minHeight: 34),
                  isSelected: [!_isGanttView, _isGanttView],
                  selectedColor: Colors.white,
                  fillColor: const Color(0xFF1F4E78),
                  color: Colors.grey,
                  children: const [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(Icons.list_rounded, size: 16),
                          SizedBox(width: 6),
                          Text('القائمة', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(Icons.timeline_rounded, size: 16),
                          SizedBox(width: 6),
                          Text('مخطط غانت', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                  onPressed: (index) {
                    setState(() {
                      _isGanttView = index == 1;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          if (p.tasks.isNotEmpty && !_isGanttView) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF2A3D52)
                        : Colors.grey.shade100),
              ),
              child: Row(children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: Stack(fit: StackFit.expand, children: [
                    CircularProgressIndicator(
                        value: 1,
                        strokeWidth: 7,
                        color: Colors.grey.shade200),
                    CircularProgressIndicator(
                      value: p.totalProgress,
                      strokeWidth: 7,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.transparent,
                      color: p.statusColor,
                    ),
                    Center(
                      child: Text('${(p.totalProgress * 100).toInt()}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.primary)),
                    ),
                  ]),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('tasks_summary'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      const Divider(),
                      _taskStatRow(context.tr('completed'), p.completedTasks,
                          Colors.green.shade500),
                      _taskStatRow(context.tr('in_progress'), p.inProgressTasks,
                          Colors.orange.shade500),
                      _taskStatRow(context.tr('not_started'), p.notStartedTasks,
                          Colors.grey.shade400),
                    ],
                  ),
                ),
              ]),
            ),
            Builder(
              builder: (ctx) {
                final totalAllocated = p.tasks.fold(0.0, (sum, t) => sum + t.allocatedBudget);
                final allocatedPct = p.budget > 0 ? (totalAllocated / p.budget).clamp(0.0, 1.0) : 0.0;
                final isExceeded = totalAllocated > p.budget;
                
                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Theme.of(ctx).brightness == Brightness.dark
                            ? const Color(0xFF2A3D52)
                            : Colors.grey.shade100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.pie_chart_rounded, color: Colors.green, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'توزيع ميزانية المشروع على المهام',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Tajawal'),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isExceeded ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isExceeded ? 'تجاوز الميزانية!' : 'ميزانية متوازنة',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Tajawal',
                                  color: isExceeded ? Colors.red : Colors.green),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الميزانية الإجمالية للمشروع:',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontFamily: 'Tajawal'),
                          ),
                          Text(
                            '${p.budget} ${p.currency}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'إجمالي الموزع على المهام:',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontFamily: 'Tajawal'),
                          ),
                          Text(
                            '$totalAllocated ${p.currency}',
                            style: TextStyle(
                              fontSize: 12, 
                              fontWeight: FontWeight.bold, 
                              color: isExceeded ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: allocatedPct,
                          backgroundColor: Colors.grey.shade200,
                          color: isExceeded ? Colors.red : Colors.green,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'نسبة التوزيع: ${(allocatedPct * 100).toInt()}%',
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                          if (!isExceeded)
                            Text(
                              'المتبقي غير الموزع: ${p.budget - totalAllocated} ${p.currency}',
                              style: const TextStyle(fontSize: 10, color: Colors.grey, fontFamily: 'Tajawal'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          Expanded(
            child: p.tasks.isEmpty
                ? Center(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.assignment_outlined,
                              size: 72,
                              color: Colors.grey.shade300),
                          const SizedBox(height: 14),
                          Text(context.tr('no_tasks_recorded'),
                              style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                        ]))
                : (_isGanttView 
                    ? _buildGanttChartView(p) 
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                        itemCount: p.tasks.length,
                        itemBuilder: (ctx, i) {
                          final task = p.tasks[i];
                          final prog = task.progress;
                          return Dismissible(
                            key: Key(task.name + i.toString()),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (dir) async {
                              if (!widget.currentUser.tasksDelete) {
                                _showAccessDenied();
                                return false;
                              }
                              return true;
                            },
                            onDismissed: (_) async {
                              final deletedTaskName = task.name;
                              _updateState(() => p.tasks.removeAt(i));
                              await _dataService.logAction(
                                  widget.currentUser.username,
                                  'حذف مهمة: "$deletedTaskName" من المشروع "${p.name}"',
                                  'Tasks',
                                  details: p.name);
                            },
                            background: Container(
                              decoration: BoxDecoration(
                                  color: Colors.red.shade400,
                                  borderRadius: BorderRadius.circular(20)),
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 24),
                              margin: const EdgeInsets.only(bottom: 14),
                              child: const Icon(Icons.delete_sweep_rounded,
                                  color: Colors.white, size: 28),
                            ),
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 14),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF16A085)
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                              Icons.engineering_rounded,
                                              color: Color(0xFF16A085),
                                              size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(context.trDynamic(task.name),
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14)),
                                              if (task.milestone != null && task.milestone!.isNotEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2.0),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF1F4E78).withValues(alpha: 0.1),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      context.trDynamic(task.milestone!),
                                                      style: const TextStyle(fontSize: 10, color: Color(0xFF1F4E78), fontWeight: FontWeight.bold),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (widget.currentUser.tasksEdit)
                                          IconButton(
                                            icon: const Icon(
                                                Icons.edit_note_rounded,
                                                color: Colors.grey,
                                                size: 20),
                                            onPressed: () =>
                                                _showEditTaskDialog(i),
                                            padding: EdgeInsets.zero,
                                            constraints:
                                                const BoxConstraints(),
                                          ),
                                      ]),
                                      
                                      // Task dates & Assignee & Budget
                                      if (task.startDate != null || task.endDate != null || task.dueDate != null || (task.assignedTo != null && task.assignedTo!.isNotEmpty) || task.allocatedBudget > 0.0)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (task.startDate != null || task.endDate != null)
                                                Text(
                                                  '${task.startDate != null ? DateFormat('yyyy/MM/dd').format(task.startDate!) : '---'}'
                                                  '  →  '
                                                  '${task.endDate != null ? DateFormat('yyyy/MM/dd').format(task.endDate!) : '---'}',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey.shade500),
                                                ),
                                              if (task.dueDate != null)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2.0),
                                                  child: Text(
                                                    '${context.tr('due_date')}: ${DateFormat('yyyy/MM/dd').format(task.dueDate!)}',
                                                    style: const TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              if (task.assignedTo != null && task.assignedTo!.isNotEmpty)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2.0),
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.person_outline_rounded, size: 12, color: Colors.grey),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        context.trDynamic(task.assignedTo!),
                                                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              if (task.allocatedBudget > 0.0)
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2.0),
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.monetization_on_outlined, size: 12, color: Colors.green),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'الميزانية المخصصة للمهمة: ${task.allocatedBudget} ${p.currency}',
                                                        style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      const SizedBox(height: 12),
                                      Row(children: [
                                        IconButton(
                                          icon: Icon(
                                              Icons.remove_circle_rounded,
                                              color: Colors.red.shade300,
                                              size: 26),
                                          onPressed: () async {
                                            if (!widget.currentUser.canEdit) {
                                              _showAccessDenied();
                                              return;
                                            }
                                            bool changed = false;
                                            _updateState(() {
                                              if (task.progress > 0.0) {
                                                task.progress =
                                                    (task.progress - 0.10)
                                                        .clamp(0.0, 1.0);
                                                task.status =
                                                    task.progress == 0.0
                                                        ? context.tr('not_started_yet')
                                                        : context.tr('in_progress');
                                                changed = true;
                                              }
                                            });
                                            if (changed) {
                                              await _dataService.logAction(
                                                  widget.currentUser.username,
                                                  'تعديل نسبة إنجاز المهمة: "${task.name}" إلى ${(task.progress * 100).toInt()}% للمشروع "${p.name}"',
                                                  'Tasks',
                                                  details: p.name);
                                            }
                                          },
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: LinearProgressIndicator(
                                                value: prog,
                                                backgroundColor:
                                                    Colors.grey.shade200,
                                                color: prog == 1.0
                                                    ? Colors.green.shade500
                                                    : const Color(0xFF1F4E78),
                                                minHeight: 10,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(context.trDynamic(task.status),
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: prog == 1.0
                                                            ? Colors.green
                                                            : Colors
                                                                .grey.shade600)),
                                                Text(
                                                    '${(prog * 100).toInt()}%',
                                                    style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold)),
                                              ],
                                            ),
                                          ]),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: Icon(
                                              Icons.add_circle_rounded,
                                              color: Colors.green.shade400,
                                              size: 26),
                                          onPressed: () async {
                                            if (!widget.currentUser.canEdit) {
                                              _showAccessDenied();
                                              return;
                                            }
                                            bool changed = false;
                                            _updateState(() {
                                              if (task.progress < 1.0) {
                                                task.progress =
                                                    (task.progress + 0.10)
                                                        .clamp(0.0, 1.0);
                                                task.status =
                                                    task.progress == 1.0
                                                        ? context.tr('completed_status')
                                                        : context.tr('in_progress');
                                                changed = true;
                                              }
                                            });
                                            if (changed) {
                                              await _dataService.logAction(
                                                  widget.currentUser.username,
                                                  'تعديل نسبة إنجاز المهمة: "${task.name}" إلى ${(task.progress * 100).toInt()}% للمشروع "${p.name}"',
                                                  'Tasks',
                                                  details: p.name);
                                            }
                                          },
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ]),
                                    ]),
                              ),
                            ),
                          );
                        },
                      )),
          ),
          copyright,
        ],
      ),
    );
  }

  Widget _buildGanttChartView(ProjectData p) {
    // Find timeline boundary dates
    DateTime minDate = p.startDate ?? DateTime.now();
    DateTime maxDate = p.endDate ?? DateTime.now().add(const Duration(days: 30));

    for (final t in p.tasks) {
      if (t.startDate != null && t.startDate!.isBefore(minDate)) {
        minDate = t.startDate!;
      }
      final end = t.endDate ?? t.dueDate;
      if (end != null && end.isAfter(maxDate)) {
        maxDate = end;
      }
    }

    minDate = DateTime(minDate.year, minDate.month, minDate.day);
    maxDate = DateTime(maxDate.year, maxDate.month, maxDate.day);

    if (maxDate.isBefore(minDate) || maxDate.isAtSameMomentAs(minDate)) {
      maxDate = minDate.add(const Duration(days: 30));
    }

    final totalDays = maxDate.difference(minDate).inDays + 1;
    const double dayWidth = 40.0;
    const double headerHeight = 44.0;
    const double rowHeight = 60.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Sticky Task List Column
          Container(
            width: 130,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161F2B) : Colors.white,
              border: Border(
                right: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300, width: 1.5),
              ),
            ),
            child: Column(
              children: [
                Container(
                  height: headerHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1F2B3A) : Colors.grey.shade100,
                    border: Border(
                      bottom: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300, width: 1.5),
                    ),
                  ),
                  child: Text(
                    'النشاط',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: p.tasks.length,
                    itemBuilder: (ctx, idx) {
                      final t = p.tasks[idx];
                      return Container(
                        height: rowHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
                          ),
                        ),
                        child: Text(
                          context.trDynamic(t.name),
                          textDirection: context.lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal',
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Scrollable Timeline Grid
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: totalDays * dayWidth,
                child: Column(
                  children: [
                    // Timeline Header
                    Container(
                      height: headerHeight,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1A2431) : Colors.grey.shade50,
                        border: Border(
                          bottom: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300, width: 1.5),
                        ),
                      ),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalDays,
                        itemBuilder: (ctx, idx) {
                          final date = minDate.add(Duration(days: idx));
                          final isWeekend = date.weekday == DateTime.friday || date.weekday == DateTime.saturday;
                          return Container(
                            width: dayWidth,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
                              ),
                              color: isWeekend ? Colors.red.withValues(alpha: isDark ? 0.08 : 0.05) : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  DateFormat('dd').format(date),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isWeekend ? Colors.red.shade400 : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                Text(
                                  DateFormat('MM').format(date),
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: isWeekend ? Colors.red.shade300.withValues(alpha: 0.8) : Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    // Timeline Rows
                    Expanded(
                      child: ListView.builder(
                        itemCount: p.tasks.length,
                        itemBuilder: (ctx, idx) {
                          final t = p.tasks[idx];
                          final tStart = t.startDate != null 
                              ? DateTime(t.startDate!.year, t.startDate!.month, t.startDate!.day)
                              : minDate;
                          final tEnd = (t.endDate ?? t.dueDate) != null
                              ? DateTime((t.endDate ?? t.dueDate)!.year, (t.endDate ?? t.dueDate)!.month, (t.endDate ?? t.dueDate)!.day)
                              : tStart.add(const Duration(days: 3));

                          int startDayOffset = tStart.difference(minDate).inDays;
                          if (startDayOffset < 0) startDayOffset = 0;
                          
                          int durationDays = tEnd.difference(tStart).inDays + 1;
                          if (durationDays < 1) durationDays = 1;

                          if (startDayOffset + durationDays > totalDays) {
                            durationDays = totalDays - startDayOffset;
                          }

                          final leftPadding = startDayOffset * dayWidth;
                          final barWidth = durationDays * dayWidth;

                          final Color statusColor = t.progress == 1.0
                              ? Colors.green.shade600
                              : t.progress > 0.0
                                  ? const Color(0xFF1F4E78)
                                  : Colors.grey.shade400;

                          return Container(
                            height: rowHeight,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
                              ),
                            ),
                            child: Stack(
                              children: [
                                // Background grid vertical lines
                                Positioned.fill(
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: totalDays,
                                    itemBuilder: (c, gridIdx) => Container(
                                      width: dayWidth,
                                      decoration: BoxDecoration(
                                        border: Border(
                                          right: BorderSide(color: isDark ? Colors.white10.withValues(alpha: 0.3) : Colors.grey.shade100),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Timeline task progress bar
                                Positioned(
                                  left: leftPadding,
                                  top: 14,
                                  height: 32,
                                  width: barWidth,
                                  child: GestureDetector(
                                    onTap: () {
                                      if (widget.currentUser.tasksEdit) {
                                        _showEditTaskDialog(idx);
                                      }
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: statusColor, width: 1.5),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: Stack(
                                          children: [
                                            // Progress Fill
                                            FractionallySizedBox(
                                              alignment: Alignment.centerLeft,
                                              widthFactor: t.progress,
                                              child: Container(
                                                color: statusColor.withValues(alpha: 0.8),
                                              ),
                                            ),
                                            Center(
                                              child: Text(
                                                '${(t.progress * 100).toInt()}%',
                                                style: TextStyle(
                                                  color: isDark || t.progress > 0.4 ? Colors.white : Colors.black87,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceTab(ProjectData p, Widget copyright) {
    if (!widget.currentUser.financeRead) {
      return _buildAccessDeniedView(context.tr('finance'));
    }

    final budgetUsedPct = p.budget > 0 ? (p.spent / p.budget) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(children: [
        _financeCard(context.tr('approved_budget'),
            '${NumberFormat('#,##0.00', 'en_US').format(p.budget)} ${p.currency}',
            const Color(0xFF8E44AD), Icons.account_balance_rounded),
        _financeCard(context.tr('total_expenses'),
            '${NumberFormat('#,##0.00', 'en_US').format(p.spent)} ${p.currency}',
            const Color(0xFFC0392B), Icons.outbox_rounded),
        _financeCard(context.tr('remaining_balance'),
            '${NumberFormat('#,##0.00', 'en_US').format(p.remaining)} ${p.currency}',
            const Color(0xFF27AE60), Icons.savings_rounded),

        // Utilization Bar
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('budget_utilization'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 12),
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${(budgetUsedPct * 100).toStringAsFixed(1)}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: budgetUsedPct > 0.9
                                  ? Colors.red
                                  : budgetUsedPct > 0.7
                                      ? Colors.orange
                                      : const Color(0xFF27AE60))),
                      Text('of ${NumberFormat('#,##0.00', 'en_US').format(p.budget)} ${p.currency}',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 12)),
                    ]),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: budgetUsedPct.clamp(0, 1),
                    backgroundColor: Colors.grey.shade200,
                    color: budgetUsedPct > 0.9
                        ? Colors.red
                        : budgetUsedPct > 0.7
                            ? Colors.orange
                            : const Color(0xFF27AE60),
                    minHeight: 14,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pie Chart
        if (p.budget > 0)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('budget_distribution'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value: p.spent,
                            title:
                                '${(budgetUsedPct * 100).toStringAsFixed(0)}%',
                            color: const Color(0xFFC0392B),
                            radius: 70,
                            titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                fontFamily: 'Tajawal'),
                          ),
                          PieChartSectionData(
                            value: p.remaining.clamp(0, double.infinity),
                            title:
                                '${((p.remaining / p.budget) * 100).clamp(0, 100).toStringAsFixed(0)}%',
                            color: const Color(0xFF27AE60),
                            radius: 70,
                            titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                fontFamily: 'Tajawal'),
                          ),
                        ],
                        sectionsSpace: 3,
                        centerSpaceRadius: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _legendDot(const Color(0xFFC0392B), context.tr('spent_legend')),
                        const SizedBox(width: 20),
                        _legendDot(const Color(0xFF27AE60), context.tr('remaining_legend')),
                      ]),
                ],
              ),
            ),
          ),

        // Update button
        if (widget.currentUser.financeAdd || widget.currentUser.financeEdit)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2E86C1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _showEditFinanceDialog,
              icon: const Icon(Icons.edit_rounded),
              label: Text(context.tr('update_expenses'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),

        // Expense history
        if (p.expenseHistory.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('expense_history'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  const Divider(height: 16),
                  ...p.expenseHistory.take(10).map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(context.trDynamic(e.description),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13)),
                                      Text(
                                          DateFormat('yyyy/MM/dd')
                                              .format(e.date),
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey.shade500)),
                                    ]),
                              ),
                              Text('${NumberFormat('#,##0.00', 'en_US').format(e.amount)} ${p.currency}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFC0392B),
                                      fontSize: 13)),
                            ]),
                      )),
                ],
              ),
            ),
          ),
        ],

        copyright,
      ]),
    );
  }

  Widget _buildAttachmentsTab(ProjectData p, Widget copyright) {
    if (!widget.currentUser.attachmentsRead) {
      return _buildAccessDeniedView(context.tr('attachments'));
    }

    // Group attachments by date (formatted as yyyy/MM/dd)
    final Map<String, List<AttachmentItem>> groupedAttachments = {};
    for (final file in p.attachments) {
      final dateStr = DateFormat('yyyy/MM/dd').format(file.date);
      groupedAttachments.putIfAbsent(dateStr, () => []).add(file);
    }
    
    // Sort keys (dates) descending so newest folder is first
    final sortedDates = groupedAttachments.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget bodyContent;

    if (p.attachments.isEmpty) {
      bodyContent = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_zip_outlined,
                size: 72, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(context.tr('no_files_uploaded'),
                style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
    } else if (_selectedFolderDate == null) {
      // Show list of date folders
      bodyContent = GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.3,
        ),
        itemCount: sortedDates.length,
        itemBuilder: (ctx, i) {
          final dateStr = sortedDates[i];
          final count = groupedAttachments[dateStr]?.length ?? 0;
          return InkWell(
            onTap: () {
              setState(() {
                _selectedFolderDate = dateStr;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1D2633), const Color(0xFF2A3D52)]
                        : [Colors.white, const Color(0xFFF0F4F8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF39C12).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.folder_copy_rounded,
                            color: Color(0xFFF39C12),
                            size: 26,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F4E78).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count ${context.tr('files_count')}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F4E78),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } else {
      // Show files inside selected folder date
      final filesInFolder = groupedAttachments[_selectedFolderDate] ?? [];
      
      // Safety check: if folder becomes empty (e.g. files deleted), go back
      if (filesInFolder.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          setState(() {
            _selectedFolderDate = null;
          });
        });
        return const SizedBox.shrink();
      }

      bodyContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                  onPressed: () {
                    setState(() {
                      _selectedFolderDate = null;
                    });
                  },
                ),
                Text(
                  '${context.tr('back_to_folders')} > $_selectedFolderDate',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Color(0xFF1F4E78),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 160,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.0,
              ),
              itemCount: filesInFolder.length,
              itemBuilder: (ctx, i) {
                final file = filesInFolder[i];
                final isImg = ['jpg', 'jpeg', 'png'].contains(file.extension.toLowerCase());
                return InkWell(
                  onTap: () => _showAttachmentPreview(file),
                  borderRadius: BorderRadius.circular(16),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: isImg
                          ? Image.memory(file.bytes, fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  file.extension.toLowerCase() == 'pdf'
                                      ? Icons.picture_as_pdf_rounded
                                      : file.extension.toLowerCase().contains('dwg') ||
                                              file.extension.toLowerCase().contains('dxf')
                                          ? Icons.architecture_rounded
                                          : Icons.description_rounded,
                                  size: 40,
                                  color: const Color(0xFF1F4E78),
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    file.name,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Text(
                                  '.${file.extension.toUpperCase()}',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.currentUser.attachmentsAdd
          ? Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              FloatingActionButton(
                heroTag: 'btn_camera',
                backgroundColor: const Color(0xFFD35400),
                onPressed: _takeAttachmentPhoto,
                tooltip: context.tr('take_photo'),
                mini: true,
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.extended(
                heroTag: 'btn_files',
                backgroundColor: const Color(0xFF1F4E78),
                onPressed: _pickAdvancedFiles,
                icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
                label: Text(context.tr('add_files'),
                    style: const TextStyle(color: Colors.white, fontFamily: 'Tajawal')),
              ),
            ])
          : null,
      body: Column(
        children: [
          Expanded(child: bodyContent),
          copyright,
        ],
      ),
    );
  }

  Widget _buildArchiveTab(List<ReportArchive> archives, Widget copyright) {
    if (!widget.currentUser.archiveRead) {
      return _buildAccessDeniedView(context.tr('archive'));
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.tr('archived_reports_log'),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F4E78),
                    fontSize: 14)),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: IconButton(
                icon: Icon(
                  _archiveSortNewestFirst
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: const Color(0xFF1F4E78),
                  size: 20,
                ),
                tooltip: _archiveSortNewestFirst
                    ? context.tr('newest_first')
                    : context.tr('oldest_first'),
                onPressed: () => setState(
                    () => _archiveSortNewestFirst = !_archiveSortNewestFirst),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: archives.isEmpty
            ? Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open_rounded,
                          size: 72, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(context.tr('no_archived_reports'),
                          style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                    ]))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                itemCount: archives.length,
                itemBuilder: (ctx, i) {
                  final arc = archives[i];
                  final dateStr = DateFormat('yyyy/MM/dd').format(arc.date);
                  final timeStr =
                      DateFormat('HH:mm').format(arc.date);
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.picture_as_pdf_rounded,
                            color: Colors.red.shade700, size: 26),
                      ),
                      title: Text(arc.projectName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF1F4E78))),
                      subtitle: Row(children: [
                        Icon(Icons.calendar_month_rounded,
                            size: 12,
                            color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(dateStr,
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11)),
                        const SizedBox(width: 10),
                        Icon(Icons.access_time_rounded,
                            size: 12,
                            color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(timeStr,
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11)),
                      ]),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.share_rounded,
                              color: Color(0xFF2980B9), size: 20),
                          tooltip: context.tr('share'),
                          onPressed: () async => await Printing.sharePdf(
                            bytes: arc.pdfBytes,
                            filename: 'report_${arc.projectName}_$dateStr.pdf',
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.print_rounded,
                              color: Colors.grey, size: 20),
                          tooltip: context.tr('view_print'),
                          onPressed: () async => await Printing.layoutPdf(
                            onLayout: (fmt) async => arc.pdfBytes,
                          ),
                        ),
                        if (widget.currentUser.archiveDelete)
                          IconButton(
                            icon: const Icon(Icons.delete_rounded,
                                color: Colors.red, size: 20),
                            tooltip: context.tr('delete'),
                            onPressed: () async {
                              final p = widget.allProjects[_selectedProjectIndex];
                              final deletedArchiveDate = arc.date;
                              _updateState(() =>
                                  p.archives.removeWhere((a) => a.id == arc.id));
                              await _dataService.logAction(
                                  widget.currentUser.username,
                                  'حذف تقرير مؤرشف للمشروع "${p.name}"',
                                  'Archive',
                                  details: 'تاريخ الأرشفة: ${deletedArchiveDate.toIso8601String()}');
                            },
                          ),
                      ]),
                    ),
                  );
                },
              ),
      ),
      copyright,
    ]);
  }

  // ============================================================
  // HELPER WIDGETS
  // ============================================================
  Widget _infoCard(String title, String subtitle, IconData icon, Color color) =>
      Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          title: Text(title,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _financeCard(String title, String amount, Color color, IconData icon) =>
      Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          title: Text(title,
              style: const TextStyle(
                  color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(amount,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          ),
        ),
      );

  Widget _taskStatRow(String label, int count, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const Spacer(),
          Text(count.toString(),
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1F4E78))),
        ]),
      );

  Widget _legendDot(Color color, String label) => Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ]);


}

class ImageMarkupEditor extends StatefulWidget {
  final Uint8List imageBytes;
  const ImageMarkupEditor({super.key, required this.imageBytes});

  @override
  State<ImageMarkupEditor> createState() => _ImageMarkupEditorState();
}

class _ImageMarkupEditorState extends State<ImageMarkupEditor> {
  final GlobalKey _repaintKey = GlobalKey();
  ui.Image? _backgroundImage;
  bool _loadingImage = true;
  
  final List<List<Offset>> _paths = [];
  List<Offset> _currentPath = [];
  
  Color _selectedColor = const Color(0xFFC0392B); // Default red
  
  final List<Color> _colors = [
    const Color(0xFFC0392B), // Red
    const Color(0xFF27AE60), // Green
    const Color(0xFF2980B9), // Blue
    const Color(0xFFF39C12), // Yellow
    Colors.black,
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final image = await decodeImageFromList(widget.imageBytes);
      if (!mounted) return;
      setState(() {
        _backgroundImage = image;
        _loadingImage = false;
      });
    } catch (e) {
      debugPrint("Error loading image for drawing: $e");
      if (!mounted) return;
      setState(() => _loadingImage = false);
    }
  }

  Future<void> _saveAnnotatedImage() async {
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      
      final pngBytes = byteData.buffer.asUint8List();
      if (!mounted) return;
      Navigator.pop(context, pngBytes);
    } catch (e) {
      debugPrint("Error rendering annotated image: $e");
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (_loadingImage) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          context.tr('image_markup'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            tooltip: context.tr('undo'),
            onPressed: () {
              if (_paths.isNotEmpty) {
                setState(() => _paths.removeLast());
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: context.tr('clear_all'),
            onPressed: () {
              if (_paths.isNotEmpty) {
                setState(() => _paths.clear());
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.check_rounded, color: Colors.greenAccent),
            tooltip: context.tr('save_changes'),
            onPressed: _saveAnnotatedImage,
          ),
        ],
      ),
      body: Column(
        children: [
          // Color selection toolbar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: Theme.of(context).cardColor,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _colors.map((color) {
                final isSelected = _selectedColor == color;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = color),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected 
                            ? (isDark ? Colors.white : Colors.black) 
                            : Colors.transparent,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.3),
                          blurRadius: 6,
                          spreadRadius: 1,
                        )
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Main canvas drawing board
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: AspectRatio(
                    aspectRatio: _backgroundImage != null 
                        ? (_backgroundImage!.width / _backgroundImage!.height) 
                        : 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                      child: GestureDetector(
                        onPanStart: (details) {
                          setState(() {
                            _currentPath = [details.localPosition];
                            _paths.add(_currentPath);
                          });
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            _currentPath.add(details.localPosition);
                          });
                        },
                        onPanEnd: (details) {
                          _currentPath = [];
                        },
                        child: CustomPaint(
                          painter: MarkupPainter(
                            backgroundImage: _backgroundImage,
                            paths: _paths,
                            drawColor: _selectedColor,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MarkupPainter extends CustomPainter {
  final ui.Image? backgroundImage;
  final List<List<Offset>> paths;
  final Color drawColor;

  MarkupPainter({
    required this.backgroundImage,
    required this.paths,
    required this.drawColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (backgroundImage != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(0, 0, size.width, size.height),
        image: backgroundImage!,
        fit: BoxFit.contain,
      );
    }

    final paint = Paint()
      ..color = drawColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;

    for (final path in paths) {
      if (path.isEmpty) continue;
      final drawingPath = Path();
      drawingPath.moveTo(path[0].dx, path[0].dy);
      for (int i = 1; i < path.length; i++) {
        drawingPath.lineTo(path[i].dx, path[i].dy);
      }
      canvas.drawPath(drawingPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
