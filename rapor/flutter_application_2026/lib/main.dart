import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

// ============================================================
// ENTRY POINT
// ============================================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('app_data_box');
  runApp(const EngineeringReportApp());
}

// ============================================================
// APP ROOT
// ============================================================
class EngineeringReportApp extends StatefulWidget {
  const EngineeringReportApp({super.key});

  @override
  State<EngineeringReportApp> createState() => EngineeringReportAppState();
}

class EngineeringReportAppState extends State<EngineeringReportApp> {
  ThemeMode _themeMode = ThemeMode.light;
  String _lang = 'ar'; // 'ar' or 'en'

  @override
  void initState() {
    super.initState();
    _loadCustomTranslations();
  }

  Future<void> _loadCustomTranslations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('custom_task_templates');
      if (raw != null) {
        final List decoded = jsonDecode(raw);
        final Map<String, String> customMap = {};
        for (final item in decoded) {
          if (item is Map && item['ar'] != null && item['en'] != null) {
            customMap[item['ar'].toString()] = item['en'].toString();
          }
        }
        AppLocalizations.customDynamicTranslations = customMap;
      }
    } catch (e) {
      debugPrint('Error loading custom translations: $e');
    }
  }

  void toggleTheme() =>
      setState(() => _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light);

  void toggleLang() =>
      setState(() => _lang = _lang == 'ar' ? 'en' : 'ar');

  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isArabic => _lang == 'ar';
  String get lang => _lang;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نظام التقارير الهندسية',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: _lang == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child!,
        );
      },
      home: const LoginScreen(),
    );
  }

  ThemeData _buildLightTheme() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF0F4F8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1F4E78),
          primary: const Color(0xFF1F4E78),
          secondary: const Color(0xFF8EA9DB),
          brightness: Brightness.light,
        ),
        fontFamily: 'Tajawal',
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shadowColor: Colors.black.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
          margin: const EdgeInsets.only(bottom: 16),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F4E78),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontFamily: 'Tajawal',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: Color(0xFF1F4E78), width: 2),
          ),
          labelStyle: const TextStyle(color: Colors.grey),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      );

  ThemeData _buildDarkTheme() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F1923),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4A90D9),
          primary: const Color(0xFF4A90D9),
          secondary: const Color(0xFF8EA9DB),
          brightness: Brightness.dark,
          surface: const Color(0xFF1A2633),
        ),
        fontFamily: 'Tajawal',
        cardTheme: CardThemeData(
          color: const Color(0xFF1A2633),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF2A3D52), width: 1),
          ),
          margin: const EdgeInsets.only(bottom: 16),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1923),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontFamily: 'Tajawal',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1A2633),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF2A3D52)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF2A3D52)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: Color(0xFF4A90D9), width: 2),
          ),
          labelStyle: const TextStyle(color: Colors.grey),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      );
}
