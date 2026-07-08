import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import '../services/auth_provider.dart';
import 'dashboard_screen.dart';
import 'slots_screen.dart';
import 'check_in_screen.dart';
import 'check_out_screen.dart';
import 'records_screen.dart';
import 'admin_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  late List<Widget> _screens;
  late List<_NavItemConfig> _navItems;

  @override
  void initState() {
    super.initState();
    _initializeNavigation();
  }

  void _initializeNavigation() {
    final auth = context.read<AuthProvider>();
    final isAdmin = auth.isAdmin;

    _screens = [
      const DashboardScreen(),
      const SlotsScreen(),
      const CheckInScreen(),
      const CheckOutScreen(),
      const RecordsScreen(),
      if (isAdmin) const AdminScreen(),
    ];

    _navItems = [
      _NavItemConfig(
          icon: Icons.dashboard_rounded, label: 'Dashboard', index: 0),
      _NavItemConfig(icon: Icons.grid_view_rounded, label: 'Slots', index: 1),
      _NavItemConfig(
          icon: Icons.login_rounded,
          label: 'Check In',
          index: 2,
          isAccent: true),
      _NavItemConfig(icon: Icons.logout_rounded, label: 'Check Out', index: 3),
      _NavItemConfig(
          icon: Icons.receipt_long_rounded, label: 'Records', index: 4),
      if (isAdmin)
        _NavItemConfig(
            icon: Icons.admin_panel_settings_rounded, label: 'Admin', index: 5),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border:
              Border(top: BorderSide(color: Colors.white.withOpacity(0.07))),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ..._navItems
                    .map((item) => _NavItem(
                          icon: item.icon,
                          label: item.label,
                          index: item.index,
                          selected: _selectedIndex,
                          onTap: _onTap,
                          isAccent: item.isAccent,
                        ))
                    .toList(),
                // Persistent logout button to allow switching accounts from any screen
                GestureDetector(
                  onTap: () async {
                    try {
                      final auth = context.read<AuthProvider>();
                      await auth.logout();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Logout failed: ${e.toString()}'),
                        backgroundColor: AppTheme.danger,
                      ));
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(Icons.logout_rounded,
                              color: AppTheme.textSecondary, size: 22),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Logout',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onTap(int index) => setState(() => _selectedIndex = index);
}

class _NavItemConfig {
  final IconData icon;
  final String label;
  final int index;
  final bool isAccent;

  _NavItemConfig({
    required this.icon,
    required this.label,
    required this.index,
    this.isAccent = false,
  });
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int selected;
  final Function(int) onTap;
  final bool isAccent;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.selected,
    required this.onTap,
    this.isAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = index == selected;
    final color = isSelected
        ? (isAccent ? AppTheme.primary : AppTheme.primary)
        : AppTheme.textSecondary;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary.withOpacity(0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
