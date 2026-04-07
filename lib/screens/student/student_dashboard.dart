import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../services/session_manager.dart';
import '../../widgets/student_sidebar.dart';

import '../../widgets/support_chat_widget.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const StudentSidebar(currentRoute: '/student/dashboard'),
      appBar: AppBar(
        title: const Text('Student Portal'),
        elevation: 0,
        backgroundColor: AppTheme.primaryPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => context.go('/login'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Banner Section
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryPurple,
                    AppTheme.secondaryPurple,
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              padding: const EdgeInsets.only(left: 32, right: 32, top: 40, bottom: 64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome to RIASEC,',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.lilac,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Discover Your\nFuture Path',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: AppTheme.white,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            
            // Assessment Card Content (Floating over the hero)
            Transform.translate(
              offset: const Offset(0, -40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: _buildActionArea(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      floatingActionButton: const SupportChatWidget(),
    );
  }

  Widget _buildActionArea(BuildContext context) {
    final status = SessionManager().assessmentStatus;
    
    if (status == 'none' || status == 'in_progress') {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryYellow.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.psychology, size: 64, color: AppTheme.primaryYellow),
          ),
          const SizedBox(height: 24),
          Text(
            'Start your Course Assessment today!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold, color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Unlock recommendations tailored just for you based on the RIASEC behavioral models.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary, height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/student/student-details'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryYellow,
                foregroundColor: AppTheme.primaryPurple,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.rocket_launch, size: 28),
              label: const Text('Start RIASEC Test', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      );
    } else if (status == 'submitted' || status == 'pending_review') {
      return Column(
        children: [
          Icon(Icons.access_time_filled, size: 64, color: AppTheme.warning),
          const SizedBox(height: 24),
          Text(
            'Assessment Pending Review',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold, color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'You have successfully completed the test! Your guidance counselor is currently reviewing your profile to provide the best course recommendations.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary, height: 1.5,
            ),
          ),
        ],
      );
    } else { 
      return Column(
        children: [
          Icon(status == 'approved' ? Icons.verified : Icons.error_outline, size: 64, color: status == 'approved' ? AppTheme.success : AppTheme.error),
          const SizedBox(height: 24),
          Text(
            status == 'approved' ? 'Results Available!' : 'Assessment Rejected',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold, color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            status == 'approved' 
              ? 'Your counselor has approved your profile and recommended courses. View your results now.'
              : 'Your counselor has reviewed your assessment and marked it as rejected. Please view the notes or retake the assessment.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary, height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              if (status == 'rejected') ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/student/student-details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryPurple,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: AppTheme.primaryPurple),
                    ),
                    icon: const Icon(Icons.refresh, size: 28),
                    label: const Text('Retake', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.go('/student/results'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: status == 'approved' ? AppTheme.success : AppTheme.error,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: Icon(status == 'approved' ? Icons.assignment_turned_in : Icons.assignment_late, size: 28),
                  label: Text(status == 'approved' ? 'View Results' : 'View Feedback', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      );
    }
  }


}
