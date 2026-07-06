import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/models.dart';
import '../l10n/app_localizations.dart';
import '../services/data_service.dart';

// ============================================================
// PROJECT CARD WIDGET
// ============================================================
class ProjectCard extends StatelessWidget {
  final ProjectData project;
  final bool canDelete;
  final bool isDeletedTab;
  final bool isCompletedTab;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onRestore;
  final VoidCallback? onPermanentlyDelete;
  final VoidCallback? onToggleCompletion;

  const ProjectCard({
    super.key,
    required this.project,
    required this.canDelete,
    this.isDeletedTab = false,
    this.isCompletedTab = false,
    required this.onTap,
    required this.onDelete,
    this.onRestore,
    this.onPermanentlyDelete,
    this.onToggleCompletion,
  });

  @override
  Widget build(BuildContext context) {
    final progress = project.totalProgress;
    final statusColor = project.statusColor;

    return Stack(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status dot + icon row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F4E78)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.domain_rounded,
                          color: Color(0xFF1F4E78), size: 22),
                      ),
                      const Spacer(),
                      if (project.isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Text(
                            context.tr('completed_status_label'),
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: statusColor.withValues(alpha: 0.5),
                                  blurRadius: 6)
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.trDynamic(project.name),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF2C3E50)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.trDynamic(project.manager),
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (project.isOverdue) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.red.shade100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('overdue_text'),
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (project.isNearingDeadline) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.alarm_rounded, color: Colors.amber.shade800, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('days_remaining_text', arguments: {'days': project.daysRemaining.toString()}),
                            style: TextStyle(
                              color: Colors.amber.shade900,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.tr('project_progress'),
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500)),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade100,
                      color: statusColor,
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 6,
          start: 6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDeletedTab) ...[
                IconButton(
                  icon: const Icon(Icons.settings_backup_restore_rounded, color: Colors.green, size: 18),
                  tooltip: context.tr('restore'),
                  onPressed: onRestore,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_forever_rounded, color: Colors.red, size: 18),
                  tooltip: context.tr('delete_permanently'),
                  onPressed: onPermanentlyDelete,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
              ] else ...[
                if (isCompletedTab)
                  IconButton(
                    icon: const Icon(Icons.undo_rounded, color: Colors.orange, size: 18),
                    tooltip: context.tr('mark_active'),
                    onPressed: onToggleCompletion,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 18),
                    tooltip: context.tr('mark_completed'),
                    onPressed: onToggleCompletion,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                if (canDelete)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                    tooltip: context.tr('delete'),
                    onPressed: onDelete,
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// USER MANAGEMENT MODAL
// ============================================================
class AppUsersModal extends StatelessWidget {
  final List<AppUser> allUsers;
  final List<ProjectData> projects;
  final VoidCallback onUpdate;
  final AppUser currentUser;

  const AppUsersModal({
    super.key,
    required this.allUsers,
    required this.projects,
    required this.onUpdate,
    required this.currentUser,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(context.tr('manage_users_permissions'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1F4E78)),
              onPressed: () => _showAddUserForm(context),
              icon: const Icon(Icons.person_add_rounded),
              label: Text(context.tr('add_new_user')),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: allUsers.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final u = allUsers[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: u.role == 'admin'
                          ? const Color(0xFF1F4E78)
                          : u.role == 'editor'
                              ? const Color(0xFF27AE60)
                              : Colors.grey,
                      child: Text(
                          u.username.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(u.username,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        if (!u.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade700.withValues(alpha: 0.1),
                              border: Border.all(color: Colors.orange.shade700),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.tr('pending_activation'),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade700,
                                fontFamily: 'Tajawal',
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      u.role == 'admin'
                          ? context.tr('general_admin_title')
                          : u.role == 'editor'
                              ? context.tr('edit_engineer_title')
                              : context.tr('read_only_advisor_title'),
                      style: TextStyle(
                          color: u.role == 'admin'
                              ? const Color(0xFF1F4E78)
                              : u.role == 'editor'
                                  ? const Color(0xFF27AE60)
                                  : Colors.grey),
                    ),
                    trailing: u.username == 'admin'
                        ? const Icon(Icons.lock_rounded,
                            color: Colors.grey, size: 20)
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_rounded,
                                    color: Colors.blueGrey, size: 20),
                                onPressed: () => _showAddUserForm(context, userToEdit: u, index: i),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_rounded,
                                    color: Colors.red, size: 20),
                                onPressed: () async {
                                  final deletedUser = u.username;
                                  allUsers.removeAt(i);
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setString(
                                    'app_users_list',
                                    jsonEncode(allUsers
                                        .map((u) => u.toJson())
                                        .toList()),
                                  );
                                  await LocalDataService().logAction(
                                    currentUser.username,
                                    'حذف المستخدم: "$deletedUser"',
                                    'Users',
                                    details: deletedUser,
                                  );
                                  onUpdate();
                                },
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
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel'))),
      ],
    );
  }

  void _showAddUserForm(BuildContext context, {AppUser? userToEdit, int? index}) {
    final nameCtrl = TextEditingController(text: userToEdit?.username ?? '');
    final passCtrl = TextEditingController(text: userToEdit?.password ?? '');
    String selectedRole = userToEdit?.role ?? 'editor';
    List<String> selectedProjects = List<String>.from(userToEdit?.accessibleProjectNames ?? []);

    // Granular permissions local state
    bool summaryRead = userToEdit?.summaryRead ?? true;
    bool summaryAdd = userToEdit?.summaryAdd ?? true;
    bool summaryEdit = userToEdit?.summaryEdit ?? true;
    bool summaryDelete = userToEdit?.summaryDelete ?? false;

    bool tasksRead = userToEdit?.tasksRead ?? true;
    bool tasksAdd = userToEdit?.tasksAdd ?? true;
    bool tasksEdit = userToEdit?.tasksEdit ?? true;
    bool tasksDelete = userToEdit?.tasksDelete ?? false;

    bool financeRead = userToEdit?.financeRead ?? true;
    bool financeAdd = userToEdit?.financeAdd ?? true;
    bool financeEdit = userToEdit?.financeEdit ?? true;
    bool financeDelete = userToEdit?.financeDelete ?? false;

    bool attachmentsRead = userToEdit?.attachmentsRead ?? true;
    bool attachmentsAdd = userToEdit?.attachmentsAdd ?? true;
    bool attachmentsEdit = userToEdit?.attachmentsEdit ?? true;
    bool attachmentsDelete = userToEdit?.attachmentsDelete ?? false;

    bool archiveRead = userToEdit?.archiveRead ?? true;
    bool archiveAdd = userToEdit?.archiveAdd ?? true;
    bool archiveEdit = userToEdit?.archiveEdit ?? true;
    bool archiveDelete = userToEdit?.archiveDelete ?? false;
    bool isActive = userToEdit?.isActive ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Widget buildModulePermissionsCard(
            String moduleTitle,
            bool readVal,
            ValueSetter<bool> onReadChanged,
            bool addVal,
            ValueSetter<bool> onAddChanged,
            bool editVal,
            ValueSetter<bool> onEditChanged,
            bool deleteVal,
            ValueSetter<bool> onDeleteChanged,
          ) {
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moduleTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF1F4E78),
                        fontFamily: 'Tajawal',
                      ),
                    ),
                    const Divider(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: readVal,
                              onChanged: (v) => onReadChanged(v ?? false),
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(context.tr('read'),
                                style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal')),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: addVal,
                              onChanged: (v) => onAddChanged(v ?? false),
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(context.tr('add'),
                                style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal')),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: editVal,
                              onChanged: (v) => onEditChanged(v ?? false),
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(context.tr('edit'),
                                style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal')),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: deleteVal,
                              onChanged: (v) => onDeleteChanged(v ?? false),
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(context.tr('delete'),
                                style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal')),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(
                userToEdit != null
                    ? context.tr('edit_user')
                    : context.tr('define_new_user'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: nameCtrl,
                      decoration:
                          InputDecoration(labelText: '${context.tr('username')} *')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration:
                          InputDecoration(labelText: '${context.tr('password')} *')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration:
                        InputDecoration(labelText: context.tr('permission_role')),
                    items: [
                      DropdownMenuItem(
                          value: 'admin',
                          child: Text(context.tr('full_admin'))),
                      DropdownMenuItem(
                          value: 'editor',
                          child: Text(context.tr('edit_engineer_role'))),
                      DropdownMenuItem(
                          value: 'viewer',
                          child: Text(context.tr('read_only_advisor_role'))),
                    ],
                    onChanged: (v) => setSt(() {
                      selectedRole = v ?? 'viewer';
                      if (selectedRole == 'admin') {
                        summaryRead = true;
                        summaryAdd = true;
                        summaryEdit = true;
                        summaryDelete = true;
                        tasksRead = true;
                        tasksAdd = true;
                        tasksEdit = true;
                        tasksDelete = true;
                        financeRead = true;
                        financeAdd = true;
                        financeEdit = true;
                        financeDelete = true;
                        attachmentsRead = true;
                        attachmentsAdd = true;
                        attachmentsEdit = true;
                        attachmentsDelete = true;
                        archiveRead = true;
                        archiveAdd = true;
                        archiveEdit = true;
                        archiveDelete = true;
                      } else if (selectedRole == 'editor') {
                        summaryRead = true;
                        summaryAdd = true;
                        summaryEdit = true;
                        summaryDelete = false;
                        tasksRead = true;
                        tasksAdd = true;
                        tasksEdit = true;
                        tasksDelete = false;
                        financeRead = true;
                        financeAdd = true;
                        financeEdit = true;
                        financeDelete = false;
                        attachmentsRead = true;
                        attachmentsAdd = true;
                        attachmentsEdit = true;
                        attachmentsDelete = false;
                        archiveRead = true;
                        archiveAdd = true;
                        archiveEdit = true;
                        archiveDelete = false;
                      } else if (selectedRole == 'viewer') {
                        summaryRead = true;
                        summaryAdd = false;
                        summaryEdit = false;
                        summaryDelete = false;
                        tasksRead = true;
                        tasksAdd = false;
                        tasksEdit = false;
                        tasksDelete = false;
                        financeRead = true;
                        financeAdd = false;
                        financeEdit = false;
                        financeDelete = false;
                        attachmentsRead = true;
                        attachmentsAdd = false;
                        attachmentsEdit = false;
                        attachmentsDelete = false;
                        archiveRead = true;
                        archiveAdd = false;
                        archiveEdit = false;
                        archiveDelete = false;
                      }
                    }),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: Text(context.tr('account_status'),
                        style: const TextStyle(fontSize: 14, fontFamily: 'Tajawal')),
                    subtitle: Text(
                        isActive ? context.tr('active') : context.tr('inactive'),
                        style: TextStyle(
                            fontSize: 12,
                            color: isActive ? Colors.green : Colors.red,
                            fontFamily: 'Tajawal')),
                    value: isActive,
                    onChanged: (v) => setSt(() => isActive = v),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr('granular_permissions'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.grey,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  buildModulePermissionsCard(
                    context.tr('summary'),
                    summaryRead,
                    (v) => setSt(() => summaryRead = v),
                    summaryAdd,
                    (v) => setSt(() => summaryAdd = v),
                    summaryEdit,
                    (v) => setSt(() => summaryEdit = v),
                    summaryDelete,
                    (v) => setSt(() => summaryDelete = v),
                  ),
                  buildModulePermissionsCard(
                    context.tr('tasks'),
                    tasksRead,
                    (v) => setSt(() => tasksRead = v),
                    tasksAdd,
                    (v) => setSt(() => tasksAdd = v),
                    tasksEdit,
                    (v) => setSt(() => tasksEdit = v),
                    tasksDelete,
                    (v) => setSt(() => tasksDelete = v),
                  ),
                  buildModulePermissionsCard(
                    context.tr('finance'),
                    financeRead,
                    (v) => setSt(() => financeRead = v),
                    financeAdd,
                    (v) => setSt(() => financeAdd = v),
                    financeEdit,
                    (v) => setSt(() => financeEdit = v),
                    financeDelete,
                    (v) => setSt(() => financeDelete = v),
                  ),
                  buildModulePermissionsCard(
                    context.tr('attachments'),
                    attachmentsRead,
                    (v) => setSt(() => attachmentsRead = v),
                    attachmentsAdd,
                    (v) => setSt(() => attachmentsAdd = v),
                    attachmentsEdit,
                    (v) => setSt(() => attachmentsEdit = v),
                    attachmentsDelete,
                    (v) => setSt(() => attachmentsDelete = v),
                  ),
                  buildModulePermissionsCard(
                    context.tr('archive'),
                    archiveRead,
                    (v) => setSt(() => archiveRead = v),
                    archiveAdd,
                    (v) => setSt(() => archiveAdd = v),
                    archiveEdit,
                    (v) => setSt(() => archiveEdit = v),
                    archiveDelete,
                    (v) => setSt(() => archiveDelete = v),
                  ),
                  if (selectedRole == 'viewer' &&
                      projects.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(context.tr('allowed_projects'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Colors.grey,
                              fontFamily: 'Tajawal')),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 140,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListView(
                        children: projects
                            .map((p) => CheckboxListTile(
                                  title: Text(context.trDynamic(p.name),
                                      style: const TextStyle(fontSize: 12, fontFamily: 'Tajawal')),
                                  value:
                                      selectedProjects.contains(p.name),
                                  onChanged: (v) => setSt(() {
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
                ]),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(context.tr('cancel'))),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.isNotEmpty &&
                      passCtrl.text.isNotEmpty) {
                    final updatedUser = AppUser(
                      username: nameCtrl.text.trim(),
                      password: passCtrl.text,
                      role: selectedRole,
                      canDelete: selectedRole == 'admin',
                      canEdit: selectedRole != 'viewer',
                      canRead: true,
                      accessibleProjectNames: selectedRole == 'viewer'
                          ? selectedProjects
                          : [],
                      isActive: isActive,
                      summaryRead: summaryRead,
                      summaryAdd: summaryAdd,
                      summaryEdit: summaryEdit,
                      summaryDelete: summaryDelete,
                      tasksRead: tasksRead,
                      tasksAdd: tasksAdd,
                      tasksEdit: tasksEdit,
                      tasksDelete: tasksDelete,
                      financeRead: financeRead,
                      financeAdd: financeAdd,
                      financeEdit: financeEdit,
                      financeDelete: financeDelete,
                      attachmentsRead: attachmentsRead,
                      attachmentsAdd: attachmentsAdd,
                      attachmentsEdit: attachmentsEdit,
                      attachmentsDelete: attachmentsDelete,
                      archiveRead: archiveRead,
                      archiveAdd: archiveAdd,
                      archiveEdit: archiveEdit,
                      archiveDelete: archiveDelete,
                    );
                    if (userToEdit != null && index != null) {
                      allUsers[index] = updatedUser;
                      await LocalDataService().logAction(
                        currentUser.username,
                        'تعديل صلاحيات/بيانات المستخدم: "${updatedUser.username}"',
                        'Users',
                        details: updatedUser.username,
                      );
                    } else {
                      allUsers.add(updatedUser);
                      await LocalDataService().logAction(
                        currentUser.username,
                        'إضافة مستخدم جديد: "${updatedUser.username}"',
                        'Users',
                        details: updatedUser.username,
                      );
                    }
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString(
                      'app_users_list',
                      jsonEncode(
                          allUsers.map((u) => u.toJson()).toList()),
                    );
                    onUpdate();
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child: Text(context.tr('save_changes')),
              ),
            ],
          );
        },
      ),
    );
  }
}
