import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/data_service.dart';
import '../l10n/app_localizations.dart';
import '../main.dart';
import 'project_selection_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isRegistering = false;
  List<AppUser> _users = [];
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  final DataService _dataService = LocalDataService();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
    _loadUsers();
  }

  @override
  void dispose() {
    _animController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final users = await _dataService.loadUsers();
    setState(() => _users = users);
  }

  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 400));
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    try {
      final user = _users.firstWhere(
        (u) =>
            u.username.toLowerCase() == username.toLowerCase() &&
            u.password == password,
      );
      if (!user.isActive) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showSnackBar(context.tr('account_pending_activation'));
        }
        return;
      }
      await _dataService.logAction(user.username, 'تسجيل دخول ناجح للمستخدم ${user.username}', 'Auth');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              ProjectSelectionScreen(currentUser: user),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar(context.tr('login_failed'));
      }
    }
  }

  Future<void> _handleRegister() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (username.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showSnackBar(context.tr('all_fields_required'));
      return;
    }

    if (password != confirmPassword) {
      _showSnackBar(context.tr('passwords_do_not_match'));
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 400));

    try {
      if (_users.any((u) => u.username.toLowerCase() == username.toLowerCase())) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showSnackBar(context.tr('username_exists'));
        }
        return;
      }

      final newUser = AppUser(
        username: username,
        password: password,
        role: 'viewer',
        canDelete: false,
        canEdit: false,
        canRead: true,
        accessibleProjectNames: [],
        isActive: false,
        summaryRead: false,
        summaryAdd: false,
        summaryEdit: false,
        summaryDelete: false,
        tasksRead: false,
        tasksAdd: false,
        tasksEdit: false,
        tasksDelete: false,
        financeRead: false,
        financeAdd: false,
        financeEdit: false,
        financeDelete: false,
        attachmentsRead: false,
        attachmentsAdd: false,
        attachmentsEdit: false,
        attachmentsDelete: false,
        archiveRead: false,
        archiveAdd: false,
        archiveEdit: false,
        archiveDelete: false,
      );

      _users.add(newUser);
      await _dataService.saveUsers(_users);
      await _dataService.logAction(username, 'تسجيل حساب جديد للمستخدم: $username (بانتظار التفعيل)', 'Auth');

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRegistering = false;
          _usernameController.clear();
          _passwordController.clear();
          _confirmPasswordController.clear();
        });
        _showSnackBar(context.tr('register_success'), isError: false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar(context.tr('all_fields_required'));
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.findAncestorStateOfType<EngineeringReportAppState>();
    final isDark = appState?.isDark ?? false;
    final bg = isDark ? const Color(0xFF0F1923) : const Color(0xFFF0F4F8);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                     padding: const EdgeInsets.symmetric(
                        horizontal: 28.0, vertical: 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Logo & Title
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF1F4E78),
                                  Color(0xFF2980B9),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF1F4E78)
                                      .withValues(alpha: 0.4),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                )
                              ],
                            ),
                            child: const Icon(
                              Icons.engineering_rounded,
                              size: 72,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            context.tr('app_title'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1F4E78),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isRegistering ? context.tr('register') : context.tr('login_subtitle'),
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 44),

                          // Username
                          TextField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              labelText: context.tr('username'),
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                            ),
                            onSubmitted: (_) => _isRegistering ? _handleRegister() : _handleLogin(),
                          ),
                          const SizedBox(height: 16),

                          // Password
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: context.tr('password'),
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                                onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            onSubmitted: (_) => _isRegistering ? _handleRegister() : _handleLogin(),
                          ),
                          
                          // Confirm Password (Only for Registration)
                          if (_isRegistering) ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: _confirmPasswordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: context.tr('confirm_password'),
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                              ),
                              onSubmitted: (_) => _handleRegister(),
                            ),
                          ],
                          const SizedBox(height: 30),

                          // Primary Action Button
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF1F4E78),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: _isLoading
                                  ? null
                                  : (_isRegistering ? _handleRegister : _handleLogin),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2.5),
                                    )
                                  : Text(
                                      _isRegistering ? context.tr('register') : context.tr('login'),
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Register / Login Switch Link
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _isRegistering = !_isRegistering;
                                _usernameController.clear();
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                              });
                            },
                            child: Text(
                              _isRegistering
                                  ? context.tr('have_account')
                                  : context.tr('no_account'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Theme & Language Toggles Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Theme Toggle
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                ),
                                onPressed: () => appState?.toggleTheme(),
                                icon: Icon(isDark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded),
                                label: Text(isDark
                                    ? context.tr('light_mode')
                                    : context.tr('dark_mode')),
                              ),
                              const SizedBox(width: 12),
                              // Language Toggle
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                ),
                                onPressed: () => appState?.toggleLang(),
                                icon: const Icon(Icons.language_rounded),
                                label: Text(appState?.isArabic ?? true ? 'English' : 'العربية'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Text(
                  context.tr('developed_by'),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
