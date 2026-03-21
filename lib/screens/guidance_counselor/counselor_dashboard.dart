import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/counselor_sidebar.dart';

class CounselorDashboard extends StatefulWidget {
  const CounselorDashboard({super.key});

  @override
  State<CounselorDashboard> createState() => _CounselorDashboardState();
}

class _CounselorDashboardState extends State<CounselorDashboard> {
  final _session = SessionManager();
  String _timeFilter = 'today';
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getDashboardStats(_timeFilter);
      if (data['status'] == 'success') {
        setState(() => _stats = data);
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  String get takenLabel {
    switch (_timeFilter) {
      case 'today': return 'Taken Today';
      case 'week': return 'Taken This Week';
      case 'month': return 'Taken This Month';
      case 'all': return 'Total Taken';
      default: return 'Taken';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CounselorSidebar(currentRoute: '/guidance-counselor/dashboard'),
      appBar: AppBar(
        title: const Text('Counselor Dashboard'),
        elevation: 0,
        backgroundColor: AppTheme.primaryPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: _loadStats,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              _session.logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Premium Hero Banner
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
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.white.withOpacity(0.2),
                      child: const Icon(Icons.psychology, size: 40, color: AppTheme.white),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back,',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppTheme.lilac,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_session.counselorFirstName ?? 'Counselor'}!',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: AppTheme.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Overview Section (Floating up)
              Transform.translate(
                offset: const Offset(0, -32),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    children: [
                      // Time Filter inside a distinct card-like wrapper
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'today', label: Text('Today')),
                            ButtonSegment(value: 'week',  label: Text('Week')),
                            ButtonSegment(value: 'month', label: Text('Month')),
                            ButtonSegment(value: 'all',   label: Text('All Time')),
                          ],
                          selected: {_timeFilter},
                          onSelectionChanged: (s) {
                            setState(() => _timeFilter = s.first);
                            _loadStats();
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(40.0),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else ...[
                        // Stat Cards Grid
                        Row(
                          children: [
                            Expanded(child: _statCard(
                              context, 'Pending',
                              '${_stats['pendingCount'] ?? 0}',
                              Icons.pending_actions, AppTheme.warning,
                              () => context.go('/guidance-counselor/pending-approvals'),
                            )),
                            const SizedBox(width: 16),
                            Expanded(child: _statCard(
                              context, 'Students',
                              '${_stats['totalStudents'] ?? 0}',
                              Icons.people, AppTheme.info,
                              () => context.go('/guidance-counselor/student-records'),
                            )),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _statCard(
                              context, takenLabel,
                              '${_stats['assessmentsPeriod'] ?? 0}',
                              Icons.assessment, AppTheme.success,
                              () => context.go('/guidance-counselor/monitoring'),
                            )),
                            const SizedBox(width: 16),
                            Expanded(child: _statCard(
                              context, 'Live Now',
                              '${_stats['inProgress'] ?? 0}',
                              Icons.sensors, AppTheme.primaryPurple,
                              () => context.go('/guidance-counselor/monitoring'),
                            )),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Analytics Section
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryYellow.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.analytics, color: AppTheme.primaryPurple),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Analytics Overview',
                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(child: _analyticItem(
                                      'Approval Rate',
                                      '${_stats['approvalRate'] ?? 0}%',
                                      AppTheme.success,
                                      Icons.trending_up,
                                    )),
                                    const SizedBox(width: 16),
                                    Expanded(child: _analyticItem(
                                      'Feedback Given',
                                      '${_stats['feedbackGiven'] ?? 0}',
                                      AppTheme.primaryPurple,
                                      Icons.feedback_outlined,
                                    )),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(child: _analyticItem(
                                      'Top Course',
                                      '${_stats['topCourse'] ?? 'No data'}',
                                      AppTheme.info,
                                      Icons.school,
                                    )),
                                    const SizedBox(width: 16),
                                    Expanded(child: _analyticItem(
                                      'Dominant Type',
                                      '${_stats['topRiasec'] ?? 'N/A'}',
                                      const Color(0xFFF5A623),
                                      Icons.pie_chart,
                                    )),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(BuildContext context, String label, String value,
      IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 0,
      color: AppTheme.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _analyticItem(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.05),
            color.withOpacity(0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
             padding: const EdgeInsets.all(12),
             decoration: BoxDecoration(
               color: AppTheme.white,
               shape: BoxShape.circle,
               boxShadow: [
                 BoxShadow(color: color.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))
               ],
             ),
             child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}