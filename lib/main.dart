import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/settings_service.dart';
import 'stylekit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FossPdfApp());
}

class FossPdfApp extends StatefulWidget {
  const FossPdfApp({super.key});

  @override
  State<FossPdfApp> createState() => _FossPdfAppState();
}

class _FossPdfAppState extends State<FossPdfApp> {
  ThemeMode _themeMode = ThemeMode.light;
  final SettingsService _settingsService = SettingsService();

  @override
  void initState() {
    super.initState();
    _loadSavedTheme();
  }

  Future<void> _loadSavedTheme() async {
    final mode = await _settingsService.loadThemeMode();
    if (mounted) {
      setState(() {
        _themeMode = mode;
      });
    }
  }

  void _handleThemeModeChanged(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
    _settingsService.saveThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FOSS PDF Manager',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: StyleKit.lightTheme,
      darkTheme: StyleKit.darkTheme,
      home: HomeScreen(
        themeMode: _themeMode,
        onThemeModeChanged: _handleThemeModeChanged,
      ),
    );
  }
}
