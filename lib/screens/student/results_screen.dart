import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/student_sidebar.dart';

class ResultsScreen extends StatefulWidget {
  final int? assessmentId;

  const ResultsScreen({super.key, this.assessmentId});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _session = SessionManager();
  bool _isLoading = true;
  Map<String, dynamic>? _resultsData;
  String? _error;

  int? get _assessmentId => widget.assessmentId ?? _session.currentAssessmentId;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    if (_assessmentId == null) {
      setState(() {
        _error = 'No assessment found.';
        _isLoading = false;
      });
      return;
    }
    try {
      final data = await ApiService.getResults(_assessmentId!);
      if (data['status'] == 'success') {
        setState(() {
          _resultsData = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = data['message'];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load results.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: StudentSidebar(currentRoute: '/student/results'),
      appBar: AppBar(
        title: const Text('Assessment Results'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => context.go('/student/dashboard'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _buildResults(),
    );
  }

  Widget _buildResults() {
    final scores   = _resultsData!['scores'] as Map<String, dynamic>;
    final primary  = _resultsData!['primaryType'] as String;
    final secondary = _resultsData!['secondaryType'] as String;
    final tertiary = _resultsData!['tertiaryType'] as String;
    final recs     = _resultsData!['recommendations'] as List<dynamic>;
    final status   = _resultsData!['assessmentStatus'] as String;

    // Sort scores descending for display
    final sortedScores = scores.entries.toList()
      ..sort((a, b) =>
          (b.value['percentage'] as num).compareTo(a.value['percentage'] as num));

    // If pending, show a dedicated pending view instead of scores
    if (status == 'pending_review') {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.access_time_filled, size: 80, color: AppTheme.warning),
              ),
              const SizedBox(height: 32),
              Text(
                'Assessment Results Pending',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your assessment has been successfully recorded!\n\nA guidance counselor is currently reviewing your results to provide you with the best course recommendations tailored to your profile. Please check back later.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black54),
              ),
              const SizedBox(height: 40),
              // Email note
              Card(
                color: AppTheme.primaryPurple.withOpacity(0.05),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.mark_email_unread_outlined, color: AppTheme.primaryPurple, size: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'You will receive an email notification once your results have been approved and your detailed profile is ready.',
                          style: TextStyle(color: AppTheme.primaryPurple, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    // If rejected, show a dedicated rejected view instead of scores
    if (status == 'rejected') {
      final feedback = _resultsData!['feedbackNotes'] as String?;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline, size: 80, color: AppTheme.error),
              ),
              const SizedBox(height: 32),
              Text(
                'Assessment Rejected',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your counselor has reviewed your assessment and marked it as rejected.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black54),
              ),
              const SizedBox(height: 24),
              if (feedback != null && feedback.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Counselor Notes:', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                      const SizedBox(height: 8),
                      Text(feedback, style: const TextStyle(fontSize: 15, height: 1.4)),
                    ],
                  ),
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      );
    }

    // Approved View
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.celebration, size: 64, color: AppTheme.success),
                  const SizedBox(height: 16),
                  Text(
                    'Assessment Completed!',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Results approved by your counselor',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Top 3 types
                  Text(
                    'Your Interest Profile',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _typeChip(primary, rank: 1),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('+', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      _typeChip(secondary, rank: 2),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('+', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      _typeChip(tertiary, rank: 3),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Scores
          Text(
            'Your RIASEC Scores',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...sortedScores.map((entry) {
            final type       = entry.key;
            final percentage = (entry.value['percentage'] as num).toDouble();
            return _scoreCard(context, type, percentage);
          }),
          const SizedBox(height: 24),

          // Recommended Courses
          if (recs.isNotEmpty) ...[
            Text(
              'Recommended Courses',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...recs.take(3).toList().asMap().entries.map((entry) {
              final idx = entry.key;
              final rec = entry.value as Map<String, dynamic>;
              return _courseCard(context, idx + 1, rec);
            }),
            const SizedBox(height: 24),
          ],
          
          // AI Counselor Insights
          if (_resultsData!['aiAnalysis'] != null && _resultsData!['aiAnalysis'].isNotEmpty) ...[
            Text(
              '✨ AI Counselor Insights',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              color: AppTheme.primaryPurple.withOpacity(0.05),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _resultsData!['aiAnalysis'],
                      style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Email note
          Card(
            color: AppTheme.primaryPurple.withOpacity(0.05),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.primaryPurple),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your results have been approved. A detailed report has been sent to your email.',
                      style: TextStyle(color: AppTheme.primaryPurple),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeChip(String type, {required int rank}) {
    final color = AppTheme.riasecColor(type);
    return Column(
      children: [
        Text(
          rank == 1 ? '1st' : rank == 2 ? '2nd' : '3rd',
          style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Chip(
          label: Text(
            '${type} - ${AppTheme.riasecName(type)}',
            style: TextStyle(
              fontWeight: rank == 1 ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
          backgroundColor: color.withOpacity(0.15),
          labelStyle: TextStyle(color: color),
          avatar: CircleAvatar(
            backgroundColor: color,
            child: Text(
              type,
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scoreCard(BuildContext context, String type, double percentage) {
    final color = AppTheme.riasecColor(type);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: color.withOpacity(0.15),
                      child: Text(
                        type,
                        style: TextStyle(color: color, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTheme.riasecName(type),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          AppTheme.riasecDescriptor(type),
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage / 100,
                minHeight: 10,
                backgroundColor: AppTheme.dividerColor,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _courseCard(BuildContext context, int rank, Map<String, dynamic> rec) {
    final type  = rec['RIASECCategory'] as String;
    final color = AppTheme.riasecColor(type);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryPurple.withOpacity(0.1),
          child: Text(
            '$rank',
            style: const TextStyle(color: AppTheme.primaryPurple, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          rec['CourseName'] as String,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Chip(
          label: Text(
            '${rec['CourseCode']} • ${AppTheme.riasecName(type)}',
            style: const TextStyle(fontSize: 11),
          ),
          backgroundColor: color.withOpacity(0.1),
          labelStyle: TextStyle(color: color),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              rec['Explanation'] ?? '',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}