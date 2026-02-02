import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'screens/home_screen.dart';
import 'screens/report_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ja_JP', null);
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OneTap Smoke Tracker',
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFf6f8f6),
        primaryColor: const Color(0xFF13ec37),
        cardColor: Colors.white,
        fontFamily: 'Noto Sans JP',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF102213),
        primaryColor: const Color(0xFF13ec37),
        cardColor: const Color(0xFF1a2e1e),
        fontFamily: 'Noto Sans JP',
      ),
      home: const MainTabScaffold(),
    );
  }
}

class MainTabScaffold extends StatefulWidget {
  const MainTabScaffold({super.key});

  @override
  State<MainTabScaffold> createState() => _MainTabScaffoldState();
}

class _MainTabScaffoldState extends State<MainTabScaffold> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(toSettings: () => setState(() => _selectedIndex = 2)),
      const ReportScreen(), // 別途実装
      const SettingsScreen(), // 別途実装
    ];

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        backgroundColor: Theme.of(context).cardColor.withOpacity(0.9),
        indicatorColor: const Color(0xFF13ec37).withOpacity(0.2),
        destinations: const [
          NavigationDestination(icon: Icon(LucideIcons.home), label: 'ホーム'),
          NavigationDestination(icon: Icon(LucideIcons.barChart3), label: 'レポート'),
          NavigationDestination(icon: Icon(LucideIcons.settings), label: '設定'),
        ],
      ),
    );
  }
}