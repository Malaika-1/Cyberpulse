
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../learning/learning_hub_screen.dart';
import '../monitor/monitor_screen.dart';
import '../control/control_center_screen.dart';
import '../logs/logs_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/wifi_provisioning_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  int _selectedIndex = 0;

  bool _loading = true;
  String _role = 'common_user';

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark => _theme.brightness == Brightness.dark;

  Color get _background => _theme.scaffoldBackgroundColor;

  Color get _navBackground => _isDark
      ? const Color(0xFF0C1220)
      : _colors.surface;

  Color get _accent => _colors.primary;

  Color get _unselected =>
      _colors.onSurface.withValues(alpha: 0.55);

  Color get _border => _colors.onSurface.withValues(
        alpha: _isDark ? 0.05 : 0.10,
      );

  // ============================================================
  // ROLE
  // ============================================================

  bool get isStudentResearcher {
    return _role == 'student_researcher';
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  // ============================================================
  // LOAD USER ROLE
  // ============================================================

  Future<void> _loadRole() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      final snapshot = await _database
          .ref('users/${user.uid}/role')
          .get();

      final role = snapshot.value?.toString().trim();

      if (!mounted) return;

      setState(() {
        _role = role == 'student_researcher'
            ? 'student_researcher'
            : 'common_user';

        _loading = false;
      });
    } catch (error) {
      debugPrint('Role loading error: $error');

      if (!mounted) return;

      setState(() {
        _role = 'common_user';
        _loading = false;
      });
    }
  }

  // ============================================================
  // PAGES
  // ============================================================

  List<Widget> get _pages {
    if (isStudentResearcher) {
      return [
        HomeScreen(
          isStudentResearcher: true,
          role: _role,
          onSettings: _openSettings,
        ),

        const LearningHubScreen(),

        MonitorScreen(
          isStudentResearcher: true,
        ),

        ControlCenterScreen(
          isStudentResearcher: true,
        ),

        LogsScreen(
          isStudentResearcher: true,
        ),

        const WifiProvisioningScreen(),
      ];
    }

    return [
      HomeScreen(
        isStudentResearcher: false,
        role: _role,
        onSettings: _openSettings,
      ),

      MonitorScreen(
        isStudentResearcher: false,
      ),

      ControlCenterScreen(
        isStudentResearcher: false,
      ),

      LogsScreen(
        isStudentResearcher: false,
      ),

      const WifiProvisioningScreen(),
    ];
  }

  // ============================================================
  // NAVIGATION ITEMS
  // ============================================================

  List<BottomNavigationBarItem> get _items {
    if (isStudentResearcher) {
      return const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.school_outlined),
          activeIcon: Icon(Icons.school_rounded),
          label: 'Learn',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.radar_outlined),
          activeIcon: Icon(Icons.radar_rounded),
          label: 'Monitor',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.tune_outlined),
          activeIcon: Icon(Icons.tune_rounded),
          label: 'Control',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.history_outlined),
          activeIcon: Icon(Icons.history_rounded),
          label: 'Logs',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.wifi_outlined),
          activeIcon: Icon(Icons.wifi_rounded),
          label: 'Wi-Fi',
        ),
      ];
    }

    return const [
      BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home_rounded),
        label: 'Home',
      ),

      BottomNavigationBarItem(
        icon: Icon(Icons.radar_outlined),
        activeIcon: Icon(Icons.radar_rounded),
        label: 'Monitor',
      ),

      BottomNavigationBarItem(
        icon: Icon(Icons.tune_outlined),
        activeIcon: Icon(Icons.tune_rounded),
        label: 'Control',
      ),

      BottomNavigationBarItem(
        icon: Icon(Icons.history_outlined),
        activeIcon: Icon(Icons.history_rounded),
        label: 'Logs',
      ),

      BottomNavigationBarItem(
        icon: Icon(Icons.wifi_outlined),
        activeIcon: Icon(Icons.wifi_rounded),
        label: 'Wi-Fi',
      ),
    ];
  }

  // ============================================================
  // TAB CHANGE
  // ============================================================

  void _onTabChanged(int index) {
    if (index < 0 || index >= _pages.length) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  // ============================================================
  // SETTINGS
  // ============================================================

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          return SettingsScreen(
            isStudentResearcher: isStudentResearcher,
          );
        },
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    // ----------------------------------------------------------
    // LOADING
    // ----------------------------------------------------------

    if (_loading) {
      return Scaffold(
        backgroundColor: _background,
        body: Center(
          child: CircularProgressIndicator(
            color: _accent,
          ),
        ),
      );
    }

    // ----------------------------------------------------------
    // DASHBOARD
    // ----------------------------------------------------------

    final pages = _pages;

    return Scaffold(
      backgroundColor: _background,

      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),

      // --------------------------------------------------------
      // BOTTOM NAVIGATION
      // --------------------------------------------------------

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: _navBackground,
          border: Border(
            top: BorderSide(
              color: _border,
            ),
          ),
        ),

        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onTabChanged,
            items: _items,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,

            selectedItemColor: _accent,
            unselectedItemColor: _unselected,

            selectedFontSize: 10,
            unselectedFontSize: 10,
          ),
        ),
      ),
    );
  }
}
