import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../../services/session_manager.dart';

class StudentSidebar extends StatelessWidget {
  final String currentRoute;

  const StudentSidebar({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header
          DrawerHeader(
            decoration: BoxDecoration(
              color: AppTheme.primaryPurple,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Student Portal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'RIASEC Assessment',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          
          // Navigation Items
          if (SessionManager().assessmentStatus == 'none' || SessionManager().assessmentStatus == 'in_progress' || SessionManager().assessmentStatus == 'rejected')
            _buildNavItem(
              context,
              icon: Icons.quiz,
              title: 'RIASEC Assessment',
              route: '/student/student-details',
              isSelected: currentRoute == '/student/assessment' || 
                         currentRoute == '/student/student-details' ||
                         currentRoute == '/student/assessment-instructions',
            ),
          _buildNavItem(
            context,
            icon: Icons.assessment,
            title: 'View Results',
            route: '/student/results',
            isSelected: currentRoute == '/student/results',
          ),
          const Divider(),
          _buildNavItem(
            context,
            icon: Icons.dashboard,
            title: 'Main Menu',
            route: '/student/dashboard',
            isSelected: currentRoute == '/student/dashboard',
          ),
          const Divider(),
          
          // Logout
          ListTile(
            leading: const Icon(Icons.logout, color: const Color(0xFFE53E3E)),
            title: const Text(
              'Logout',
              style: TextStyle(color: const Color(0xFFE53E3E)),
            ),
            onTap: () {
              context.go('/login');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
    required bool isSelected,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? AppTheme.primaryPurple : AppTheme.textSecondary,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          color: isSelected ? AppTheme.primaryPurple : AppTheme.textPrimary,
        ),
      ),
      selected: isSelected,
      selectedTileColor: AppTheme.primaryPurple.withOpacity(0.1),
      onTap: () {
        Navigator.pop(context); // Close drawer
        if (currentRoute != route) {
          context.go(route);
        }
      },
    );
  }
}
