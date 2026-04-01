import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'donor_dashboard.dart';
import 'impact_dashboard_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DonorDashboard(),
    const ImpactDashboardScreen(),
    const NotificationsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is Authenticated && authState.role.toLowerCase() != 'donor') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final role = authState.role.toLowerCase();
            if (role == 'volunteer') {
              Navigator.pushNamedAndRemoveUntil(context, '/volunteer-tasks', (_) => false);
            } else if (role == 'ngo') {
              Navigator.pushNamedAndRemoveUntil(context, '/ngo-dashboard', (_) => false);
            } else if (role == 'admin') {
              Navigator.pushNamedAndRemoveUntil(context, '/admin-dashboard', (_) => false);
            }
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppTheme.primaryColor,
              unselectedItemColor: Colors.grey,
              showSelectedLabels: true,
              showUnselectedLabels: true,
              items: [
                BottomNavigationBarItem(icon: const Icon(Icons.dashboard_outlined), activeIcon: const Icon(Icons.dashboard), label: AppCopy.text('home')),
                BottomNavigationBarItem(icon: const Icon(Icons.bar_chart_outlined), activeIcon: const Icon(Icons.bar_chart), label: AppCopy.text('impact_dashboard')),
                BottomNavigationBarItem(icon: const Icon(Icons.notifications_outlined), activeIcon: const Icon(Icons.notifications), label: AppCopy.text('alerts')),
                BottomNavigationBarItem(icon: const Icon(Icons.person_outline), activeIcon: const Icon(Icons.person), label: AppCopy.text('profile')),
              ],
            ),
          ),
        );
      },
    );
  }
}
