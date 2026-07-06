import 'package:flutter/material.dart';
import '../main.dart';

class AppLocalizations {
  final String lang;
  AppLocalizations(this.lang);

  static Map<String, String> customDynamicTranslations = {};

  static AppLocalizations of(BuildContext context) {
    try {
      Directionality.of(context);
    } catch (_) {}
    final state = context.findAncestorStateOfType<EngineeringReportAppState>();
    final currentLang = state?.lang ?? 'ar';
    return AppLocalizations(currentLang);
  }

  static final Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      'app_title': 'نظام التقارير الهندسية الشامل',
      'login': 'تسجيل الدخول',
      'username': 'اسم المستخدم',
      'password': 'كلمة المرور',
      'login_subtitle': 'تسجيل الدخول للمتابعة',
      'login_failed': 'اسم المستخدم أو كلمة المرور غير صحيحة!',
      'light_mode': 'الوضع الفاتح',
      'dark_mode': 'الوضع الداكن',
      'developed_by': '© تطوير وتصميم: Mahmut MAHLI',
      'register': 'إنشاء حساب جديد',
      'no_account': 'ليس لديك حساب؟ سجل الآن',
      'have_account': 'لديك حساب بالفعل؟ سجل الدخول',
      'confirm_password': 'تأكيد كلمة المرور',
      'register_success': 'تم تسجيل الحساب بنجاح! سجل الدخول الآن.',
      'username_exists': 'اسم المستخدم مسجل بالفعل!',
      'passwords_do_not_match': 'كلمتا المرور غير متطابقتين!',
      'all_fields_required': 'يرجى ملء كافة الحقول!',
      
      'projects_title': 'مشاريع الشركة الهندسية',
      'switch_lang': 'تبديل اللغة',
      'switch_theme': 'تبديل المظهر',
      'manage_accounts': 'إدارة الحسابات',
      'logout': 'تسجيل الخروج',
      'new_project': 'مشروع جديد',
      'welcome': 'مرحباً،',
      'general_manager': 'المدير العام',
      'project_engineer': 'مهندس المشروع',
      'external_consultant': 'مستشار خارجي',
      'project': 'مشروع',
      'avg_progress': 'متوسط الإنجاز',
      'spent': 'منصرف',
      'search_project': 'بحث عن مشروع...',
      'all': 'الكل',
      
      'green': 'أخضر',
      'yellow': 'أصفر',
      'red': 'أحمر',
      'gray': 'رمادي',
      'blue': 'أزرق',
      
      'no_projects_yet': 'لا توجد مشاريع بعد',
      'no_search_results': 'لا توجد نتائج للبحث',
      'project_deleted': 'تم حذف المشروع.',
      'delete_project_q': 'حذف المشروع؟',
      'delete_project_confirm': 'هل أنت متأكد من حذف "{projectName}"؟ لا يمكن التراجع!',
      'cancel': 'إلغاء',
      'delete': 'حذف',
      
      'add_new_project': 'إضافة مشروع جديد',
      'project_name_req': 'اسم المشروع *',
      'manager_name': 'مهندس المشروع',
      'total_budget_req': 'الميزانية الكلية *',
      'project_location': 'موقع المشروع',
      'currency': 'العملة',
      'add': 'إضافة',
      
      'insufficient_permission': 'صلاحية غير كافية',
      'permission_error_msg': 'حسابك لا يمتلك الصلاحية الكافية لإجراء هذه العملية.',
      'ok': 'حسناً',
      
      'summary': 'الخلاصة',
      'tasks': 'المهام',
      'finance': 'المالية',
      'attachments': 'المرفقات',
      'attachment': 'المرفق',
      'preview_cad': 'عرض المخطط الهندسي',
      'entities_count': 'العناصر الهندسية',
      'zoom_hint': 'اسحب للملاحة / قرّب للتكبير',
      'dwg_convert_warning': 'ملفات DWG هي ملفات ثنائية مشفرة. يرجى تصديرها بصيغة DXF من برنامج AutoCAD لاستعراضها مباشرة كخطوط متجهة، أو يمكنك تنزيلها لفتحها خارجياً.',
      'archive': 'الأرشيف',
      
      'edit_project': 'تعديل المشروع',
      'save_changes': 'حفظ التعديلات',
      'backup_restore': 'النسخ الاحتياطي',
      'company_settings': 'إعدادات الشركة',
      'export_csv': 'تصدير CSV',
      'saved_success': 'تم الحفظ بنجاح!',
      'export_excel': 'تصدير إكسل',
      'import_excel': 'استيراد إكسل',
      'import_tasks_title': 'استيراد المهام من إكسل',
      'import_tasks_confirm': 'هل تريد استبدال كافة المهام الحالية بالمهام المستوردة أم إضافتها إليها؟',
      'replace_tasks': 'استبدال بالكامل',
      'append_tasks': 'إضافة للموجود',
      'tasks_imported_success': 'تم استيراد المهام بنجاح!',
      
      'edit_project_details': 'تعديل بيانات المشروع',
      'tab_general': 'عام',
      'tab_finance_team': 'الفريق والتمويل',
      'tab_schedule_status': 'الجدول الزمني',
      'start_date': 'تاريخ البداية',
      'end_date': 'تاريخ النهاية',
      'project_status': 'حالة المشروع',
      
      'executing_company': 'الشركة المنفذة',
      'general_status': 'الحالة العامة',
      'timeline': 'الجدول الزمني',
      'image_markup': 'تعديل ورسم الملاحظات',
      'undo': 'تراجع',
      'clear_all': 'مسح الكل',
      'rename_file': 'إعادة تسمية الملف',
      'new_name': 'الاسم الجديد',
      'rename': 'إعادة تسمية',
      'files_count': 'ملفات',
      'back_to_folders': 'العودة للمجلدات',
      'only_manager_rename': 'تعديل اسم الملف متاح فقط للمدير',
      'preview_pdf': 'معاينة ملف PDF',
      'geo_location': 'الموقع الجغرافي',
      'open_in_map': 'فتح في الخريطة',
      'notes_recommendations': 'الملاحظات والتوصيات',
      'no_notes_recorded': 'لا توجد ملاحظات مسجلة.',
      'add_note': 'إضافة ملاحظة',
      'edit_note': 'تعديل الملاحظة',
      'write_note_hint': 'اكتب الملاحظة...',
      'generate_and_archive': 'إنشاء التقرير وأرشفته',
      'report_archived_success': 'تم أرشفة التقرير بنجاح!',
      'report_title_pdf': 'تقرير حالة المشروع الهندسي',
      'basic_data_section': '1. بيانات المشروع الأساسية:',
      'financial_status_section': '2. الموقف المالي الحالي:',
      'engineering_tasks_section': '3. تقدم الأعمال والأنشطة الميدانية:',
      'notes_section': '4. الملاحظات والتوصيات:',
      'report_date': 'تاريخ التقرير:',
      'approved_by_pm': 'يعتمد، إدارة المشاريع',
      'task_name_report_header': 'النشاط الهندسي / بند العمل',
      'task_status_report_header': 'حالة البند',
      'task_progress_report_header': 'نسبة الإنجاز',
      'total_progress': 'نسبة الإنجاز الكلية',
      'completed_tasks_count': 'مهام مكتملة',
      'in_progress_tasks_count': 'قيد العمل',
      'not_started_tasks_count': 'لم تبدأ',
      
      'tasks_summary': 'ملخص المهام',
      'completed': 'مكتملة',
      'in_progress': 'قيد العمل',
      'not_started': 'لم تبدأ',
      'no_tasks_recorded': 'لا توجد مهام مسجلة',
      'add_task': 'إضافة مهمة',
      'add_eng_task': 'إضافة مهمة هندسية',
      'add_custom_task': '➕ إضافة مهمة مخصصة',
      'predefined_templates': 'القوالب الجاهزة:',
      'custom_task': 'مهمة مخصصة',
      'task_name': 'اسم المهمة',
      'edit_task': 'تعديل المهمة',
      'not_started_yet': 'لم تبدأ بعد',
      'completed_status': 'تم الإنهاء',
      'assigned_to': 'المهندس المسؤول',
      'due_date': 'تاريخ الاستحقاق',
      'milestone': 'المرحلة / المعلم الرئيسية',
      'due_date_label': 'استحقاق المهمة',
      
      'approved_budget': 'الميزانية المعتمدة',
      'total_expenses': 'إجمالي المصروفات',
      'remaining_balance': 'الرصيد المتبقي',
      'budget_utilization': 'نسبة استهلاك الميزانية',
      'budget_distribution': 'توزيع الميزانية',
      'spent_legend': 'المنصرف',
      'remaining_legend': 'المتبقي',
      'update_expenses': 'تحديث المصروفات',
      'update_financial_status': 'تحديث الموقف المالي',
      'expense_desc_opt': 'وصف المصروف (اختياري)',
      'total_current_spent': 'إجمالي المنصرف الحالي',
      'expense_history': 'سجل المصروفات',
      'description': 'الوصف',
      'amount': 'المبلغ',
      'date': 'التاريخ',
      
      'take_photo': 'التقاط صورة',
      'add_files': 'إضافة ملفات',
      'no_files_uploaded': 'لا توجد ملفات مرفوعة',
      'share': 'مشاركة',
      'view_print': 'عرض وطباعة',
      
      'archived_reports_log': 'سجل التقارير المؤرشفة:',
      'newest_first': 'الأحدث أولاً',
      'oldest_first': 'الأقدم أولاً',
      'no_archived_reports': 'لا توجد تقارير مؤرشفة بعد',
      
      'manage_users_permissions': 'إدارة المستخدمين والصلاحيات',
      'add_new_user': 'إضافة مستخدم جديد',
      'define_new_user': 'تعريف مستخدم جديد',
      'edit_user': 'تعديل بيانات المستخدم',
      'account_pending_activation': 'الحساب بانتظار التفعيل من قبل المدير',
      'account_status': 'حالة الحساب',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'pending_activation': 'بانتظار التفعيل',
      'permission_role': 'الصلاحية',
      'full_admin': 'مدير نظام كامل',
      'edit_engineer_role': 'مهندس تعديل',
      'read_only_advisor_role': 'مستشار قراءة فقط',
      'allowed_projects': 'المشاريع المسموح بها:',
      'general_admin_title': 'مدير عام',
      'edit_engineer_title': 'مهندس تعديل',
      'read_only_advisor_title': 'مستشار قراءة',
      
      'backup_export': 'تصدير نسخة احتياطية',
      'backup_export_sub': 'حفظ كل بيانات النظام كملف JSON',
      'backup_download': 'تنزيل النسخة الاحتياطية',
      'backup_restore_title': 'استعادة من ملف',
      'backup_restore_sub': 'رفع ملف JSON لاستعادة النظام',
      'upload_json_file': 'رفع ملف JSON',
      'restore_success': 'تم استعادة البيانات بنجاح!',
      'restore_failed': 'الملف تالف أو غير متوافق!',
      
      'project_progress': 'الإنجاز:',
      'company_name_label': 'اسم الشركة',
      'company_phone_label': 'رقم الهاتف',
      'company_email_label': 'البريد الإلكتروني',
      'company_address_label': 'العنوان',
      'company_logo_label': 'شعار الشركة',
      'active_projects': 'المشاريع النشطة',
      'completed_projects': 'المشاريع المنجزة',
      'deleted_projects': 'سلة المحذوفات',
      'restore': 'استعادة',
      'delete_permanently': 'حذف نهائي',
      'mark_completed': 'نقل للمنجزة',
      'mark_active': 'إعادة للنشطة',
      'project_archived': 'تم نقل المشروع للأرشيف/سلة المحذوفات',
      'project_restored': 'تم استعادة المشروع بنجاح!',
      'project_deleted_permanently': 'تم حذف المشروع نهائياً!',
      'delete_permanently_q': 'حذف المشروع نهائياً؟',
      'delete_permanently_confirm': 'هل أنت متأكد من حذف "{projectName}" نهائياً؟ لا يمكن التراجع عن هذا الإجراء!',
      'completed_status_label': 'مكتمل / منجز',
      'archive_project_confirm': 'هل أنت متأكد من نقل "{projectName}" إلى سلة المحذوفات؟',
      'archive_project_q': 'نقل المشروع إلى المحذوفات؟',
      'read': 'قراءة',
      'edit': 'تعديل',
      'overdue_alert': 'تنبيه: لقد تجاوز المشروع الجدول الزمني المحدد!',
      'nearing_deadline_alert': 'تنبيه: اقتراب موعد انتهاء المشروع المجدول!',
      'days_remaining_text': 'متبقي {days} يوم',
      'overdue_text': 'متجاوز للجدول الزمني',
      'activity_log': 'سجل النشاطات',
      'clear_logs': 'مسح السجل',
      'clear_logs_confirm': 'هل أنت متأكد من مسح سجل النشاطات بالكامل؟ لا يمكن التراجع عن هذا الإجراء!',
      'no_logs_yet': 'لا توجد نشاطات مسجلة بعد',
      'search_logs': 'بحث في السجل...',
      'filter_category': 'تصفية حسب القسم',
      'granular_permissions': 'الصلاحيات التفصيلية:',
    },
    'en': {
      'app_title': 'Comprehensive Engineering Reports System',
      'login': 'Login',
      'username': 'Username',
      'password': 'Password',
      'login_subtitle': 'Log in to continue',
      'login_failed': 'Incorrect username or password!',
      'light_mode': 'Light Mode',
      'dark_mode': 'Dark Mode',
      'developed_by': '© Developed & Designed by: Mahmut MAHLI',
      'register': 'Register New Account',
      'no_account': "Don't have an account? Register now",
      'have_account': 'Already have an account? Login',
      'confirm_password': 'Confirm Password',
      'register_success': 'Account registered successfully! Please login.',
      'username_exists': 'Username already exists!',
      'passwords_do_not_match': 'Passwords do not match!',
      'all_fields_required': 'All fields are required!',
      
      'projects_title': 'Engineering Company Projects',
      'switch_lang': 'Switch Language',
      'switch_theme': 'Switch Theme',
      'manage_accounts': 'Manage Accounts',
      'logout': 'Logout',
      'new_project': 'New Project',
      'welcome': 'Welcome,',
      'general_manager': 'General Manager',
      'project_engineer': 'Project Engineer',
      'external_consultant': 'External Consultant',
      'project': 'Project',
      'avg_progress': 'Avg Progress',
      'spent': 'Spent',
      'search_project': 'Search project...',
      'all': 'All',
      
      'green': 'Green',
      'yellow': 'Yellow',
      'red': 'Red',
      'gray': 'Gray',
      'blue': 'Blue',
      
      'no_projects_yet': 'No projects yet',
      'no_search_results': 'No search results found',
      'project_deleted': 'Project deleted.',
      'delete_project_q': 'Delete Project?',
      'delete_project_confirm': 'Are you sure you want to delete "{projectName}"? This cannot be undone!',
      'cancel': 'Cancel',
      'delete': 'Delete',
      
      'add_new_project': 'Add New Project',
      'project_name_req': 'Project Name *',
      'manager_name': 'Project Engineer',
      'total_budget_req': 'Total Budget *',
      'project_location': 'Project Location',
      'currency': 'Currency',
      'add': 'Add',
      
      'insufficient_permission': 'Insufficient Permission',
      'permission_error_msg': 'Your account does not have sufficient permissions to perform this action.',
      'ok': 'OK',
      
      'summary': 'Summary',
      'tasks': 'Tasks',
      'finance': 'Finance',
      'attachments': 'Attachments',
      'attachment': 'Attachment',
      'preview_cad': 'Preview CAD Scheme',
      'entities_count': 'Entities Count',
      'zoom_hint': 'Drag to Pan / Pinch to Zoom',
      'dwg_convert_warning': 'DWG is a closed binary format. Please export as DXF from AutoCAD to preview vector drawing directly, or download to open externally.',
      'archive': 'Archive',
      
      'edit_project': 'Edit Project',
      'save_changes': 'Save Changes',
      'backup_restore': 'Backup & Restore',
      'company_settings': 'Company Settings',
      'export_csv': 'Export CSV',
      'saved_success': 'Saved successfully!',
      'export_excel': 'Export Excel',
      'import_excel': 'Import Excel',
      'import_tasks_title': 'Import Tasks from Excel',
      'import_tasks_confirm': 'Do you want to replace all current tasks with the imported ones, or append them?',
      'replace_tasks': 'Replace All',
      'append_tasks': 'Append to Current',
      'tasks_imported_success': 'Tasks imported successfully!',
      
      'edit_project_details': 'Edit Project Details',
      'tab_general': 'General',
      'tab_finance_team': 'Team & Finance',
      'tab_schedule_status': 'Schedule',
      'start_date': 'Start Date',
      'end_date': 'End Date',
      'project_status': 'Project Status',
      
      'executing_company': 'Executing Company',
      'general_status': 'General Status',
      'timeline': 'Timeline',
      'image_markup': 'Image Markup',
      'undo': 'Undo',
      'clear_all': 'Clear All',
      'rename_file': 'Rename File',
      'new_name': 'New Name',
      'rename': 'Rename',
      'files_count': 'Files',
      'back_to_folders': 'Back to Folders',
      'only_manager_rename': 'Only manager can rename files',
      'preview_pdf': 'Preview PDF File',
      'geo_location': 'Geographical Location',
      'open_in_map': 'Open in Map',
      'notes_recommendations': 'Notes & Recommendations',
      'no_notes_recorded': 'No notes recorded.',
      'add_note': 'Add Note',
      'edit_note': 'Edit Note',
      'write_note_hint': 'Write note...',
      'generate_and_archive': 'Generate & Archive Report',
      'report_archived_success': 'Report archived successfully!',
      'report_title_pdf': 'Engineering Project Status Report',
      'basic_data_section': '1. Basic Project Data:',
      'financial_status_section': '2. Current Financial Status:',
      'engineering_tasks_section': '3. Work Progress & Field Activities:',
      'notes_section': '4. Notes & Recommendations:',
      'report_date': 'Report Date:',
      'approved_by_pm': 'Approved, Project Management',
      'task_name_report_header': 'Engineering Activity / Work Item',
      'task_status_report_header': 'Item Status',
      'task_progress_report_header': 'Progress',
      'total_progress': 'Total Progress',
      'completed_tasks_count': 'Completed Tasks',
      'in_progress_tasks_count': 'In Progress',
      'not_started_tasks_count': 'Not Started',
      
      'tasks_summary': 'Tasks Summary',
      'completed': 'Completed',
      'in_progress': 'In Progress',
      'not_started': 'Not Started',
      'no_tasks_recorded': 'No tasks recorded',
      'add_task': 'Add Task',
      'add_eng_task': 'Add Engineering Task',
      'add_custom_task': '➕ Add Custom Task',
      'predefined_templates': 'Predefined Templates:',
      'custom_task': 'Custom Task',
      'task_name': 'Task Name',
      'edit_task': 'Edit Task',
      'not_started_yet': 'Not Started Yet',
      'completed_status': 'Completed',
      'assigned_to': 'Assigned Engineer',
      'due_date': 'Due Date',
      'milestone': 'Milestone / Phase',
      'due_date_label': 'Task Due Date',
      
      'approved_budget': 'Approved Budget',
      'total_expenses': 'Total Expenses',
      'remaining_balance': 'Remaining Balance',
      'budget_utilization': 'Budget Utilization Rate',
      'budget_distribution': 'Budget Distribution',
      'spent_legend': 'Spent',
      'remaining_legend': 'Remaining',
      'update_expenses': 'Update Expenses',
      'update_financial_status': 'Update Financial Status',
      'expense_desc_opt': 'Expense Description (Optional)',
      'total_current_spent': 'Total Current Spent',
      'expense_history': 'Expense History',
      'description': 'Description',
      'amount': 'Amount',
      'date': 'Date',
      
      'take_photo': 'Take Photo',
      'add_files': 'Add Files',
      'no_files_uploaded': 'No files uploaded',
      'share': 'Share',
      'view_print': 'View & Print',
      
      'archived_reports_log': 'Archived Reports Log:',
      'newest_first': 'Newest First',
      'oldest_first': 'Oldest First',
      'no_archived_reports': 'No archived reports yet',
      
      'manage_users_permissions': 'Manage Users & Permissions',
      'add_new_user': 'Add New User',
      'define_new_user': 'Define New User',
      'edit_user': 'Edit User Details',
      'account_pending_activation': 'Account is pending activation by the manager',
      'account_status': 'Account Status',
      'active': 'Active',
      'inactive': 'Inactive',
      'pending_activation': 'Pending Activation',
      'permission_role': 'Role Permission',
      'full_admin': 'Full Administrator',
      'edit_engineer_role': 'Edit Engineer',
      'read_only_advisor_role': 'Read-only Advisor',
      'allowed_projects': 'Allowed Projects:',
      'general_admin_title': 'General Manager',
      'edit_engineer_title': 'Edit Engineer',
      'read_only_advisor_title': 'Read Advisor',
      
      'backup_export': 'Export Backup',
      'backup_export_sub': 'Save all system data as a JSON file',
      'backup_download': 'Download Backup File',
      'backup_restore_title': 'Restore from File',
      'backup_restore_sub': 'Upload JSON file to restore data',
      'upload_json_file': 'Upload JSON File',
      'restore_success': 'Data restored successfully!',
      'restore_failed': 'File is corrupted or incompatible!',
      
      'project_progress': 'Progress:',
      'company_name_label': 'Company Name',
      'company_phone_label': 'Phone Number',
      'company_email_label': 'Email Address',
      'company_address_label': 'Address',
      'company_logo_label': 'Company Logo',
      'active_projects': 'Active Projects',
      'completed_projects': 'Completed Projects',
      'deleted_projects': 'Recycle Bin',
      'restore': 'Restore',
      'delete_permanently': 'Delete Permanently',
      'mark_completed': 'Mark Completed',
      'mark_active': 'Mark Active',
      'project_archived': 'Project moved to archive/recycle bin',
      'project_restored': 'Project restored successfully!',
      'project_deleted_permanently': 'Project deleted permanently!',
      'delete_permanently_q': 'Delete Project Permanently?',
      'delete_permanently_confirm': 'Are you sure you want to delete "{projectName}" permanently? This action cannot be undone!',
      'completed_status_label': 'Completed / Finished',
      'archive_project_confirm': 'Are you sure you want to move "{projectName}" to the recycle bin?',
      'archive_project_q': 'Move project to recycle bin?',
      'read': 'Read',
      'edit': 'Edit',
      'overdue_alert': 'Alert: The project has exceeded the specified timeline!',
      'nearing_deadline_alert': 'Alert: Project scheduled end date is approaching!',
      'days_remaining_text': '{days} days left',
      'overdue_text': 'Overdue',
      'activity_log': 'Activity Log',
      'clear_logs': 'Clear Log',
      'clear_logs_confirm': 'Are you sure you want to clear the entire activity log? This cannot be undone!',
      'no_logs_yet': 'No activities recorded yet',
      'search_logs': 'Search logs...',
      'filter_category': 'Filter by Category',
      'granular_permissions': 'Detailed Permissions:',
    }
  };

  static final Map<String, String> _dynamicTranslationsEn = {
    // Project names
    'مشروع برج الأعمال السكني': 'Business Residential Tower Project',
    'مشروع برج الأعمال السكني ': 'Business Residential Tower Project',
    
    // Managers
    'م. أحمد القحطاني': 'Eng. Ahmed Al-Qahtani',
    'م. أحمد القحطاني ': 'Eng. Ahmed Al-Qahtani',
    
    // Locations
    'غازي عنتاب، الجمهورية التركية': 'Gaziantep, Republic of Turkey',
    'غازي عنتاب، الجمهورية التركية ': 'Gaziantep, Republic of Turkey',
    
    // Notes
    'تم الانتهاء من صب القواعد بنجاح.': 'Foundations casting completed successfully.',
    'تم الانتهاء من صب القواعد بنجاح': 'Foundations casting completed successfully',
    
    // Tasks / Templates
    'أعمال الحفر والإحلال': 'Excavation & Backfilling Works',
    'أساسات المبنى': 'Building Foundations',
    'أعمال الحفر والإحلال والموقع العام': 'Excavation, Backfilling & Site Grading Works',
    'أساسات المبنى (صب القواعد الخرسانية)': 'Building Foundations (Concrete Footings)',
    'أعمدة وجدران القبو وعزل الرطوبة': 'Basement Columns, Walls & Waterproofing',
    'أعمال حدادة ونجارة سقف الدور الأرضي': 'Ground Floor Slab Reinforcement & Shuttering',
    'أعمال جدران وسقف الطابق الأول المرتفع': 'First Floor Walls & Slab Construction',
    'تأسيس الشبكات الكهروميكانيكية (MEP)': 'Electromechanical (MEP) First Fix',
    'أعمال اللياسة والبطانة الداخلية': 'Plastering & Internal Wall Lining Works',
    'عزل الأسطح والحمامات مائياً وحرارياً': 'Roof & Bathrooms Waterproofing & Thermal Insulation',
    'أعمال الأبواب والشبابيك والزجاج': 'Doors, Windows & Glazing Works',
    'أعمال الكهرباء والإضاءة العامة': 'Electrical Installations & General Lighting',
    'أعمال السباكة والصرف الصحي': 'Plumbing & Sanitary Sewerage Works',
    
    // Statuses
    'يسير حسب الخطة (أخضر)': 'On Track (Green)',
    'يسير حسب الخطة': 'On Track',
    'متأخر عن الخطة (أحمر)': 'Delayed (Red)',
    'حرج ومستقر (أصفر)': 'Critical (Yellow)',
    'معلق مؤقتاً (رمادي)': 'Suspended (Gray)',
    'تحت الدراسة والتخطيط (أزرق)': 'Under Study & Planning (Blue)',
    'أخضر': 'Green',
    'أصفر': 'Yellow',
    'أحمر': 'Red',
    'رمادي': 'Gray',
    'أزرق': 'Blue',
    'تم الإنهاء': 'Completed',
    'قيد العمل': 'In Progress',
    'لم تبدأ بعد': 'Not Started Yet',
    
    // Expenses
    'مواد بناء أساسية': 'Basic Building Materials',
    'أجور العمال': 'Labor Wages',
    'معدات الحفر': 'Excavation Equipment',
    
    // Roles
    'المدير العام': 'General Manager',
    'مهندس المشروع': 'Project Engineer',
    'مستشار خارجي': 'External Consultant',
    
    // Company settings defaults
    'شركة الهندسة والمقاولات الحديثة': 'Modern Engineering & Contracting Company',
    'ص.ب 12345 - الجمهورية التركية': 'P.O. Box 12345 - Republic of Turkey',
    'الاسم الافتراضي للشركة': 'Default Company Name',
  };

  String translate(String key, {Map<String, String>? arguments}) {
    String value = _localizedValues[lang]?[key] ?? key;
    if (arguments != null) {
      arguments.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }

  String translateDynamic(String text) {
    final cleanText = text.trim();
    if (lang == 'en') {
      if (_dynamicTranslationsEn.containsKey(cleanText)) {
        return _dynamicTranslationsEn[cleanText]!;
      }
      if (customDynamicTranslations.containsKey(cleanText)) {
        return customDynamicTranslations[cleanText]!;
      }
      return text;
    } else {
      // Find the key for which the value equals cleanText
      for (final entry in _dynamicTranslationsEn.entries) {
        if (entry.value.toLowerCase() == cleanText.toLowerCase()) {
          return entry.key;
        }
      }
      for (final entry in customDynamicTranslations.entries) {
        if (entry.value.toLowerCase() == cleanText.toLowerCase()) {
          return entry.key;
        }
      }
      return text;
    }
  }
}

extension LocalizationExtension on BuildContext {
  String tr(String key, {Map<String, String>? arguments}) {
    return AppLocalizations.of(this).translate(key, arguments: arguments);
  }

  String trDynamic(String? text) {
    if (text == null || text.isEmpty) return '';
    return AppLocalizations.of(this).translateDynamic(text);
  }

  String get lang => AppLocalizations.of(this).lang;
}
