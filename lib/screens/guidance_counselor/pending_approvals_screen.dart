import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../models/riasec_models.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/counselor_sidebar.dart';

class PendingApprovalsScreen extends StatefulWidget {
  const PendingApprovalsScreen({super.key});

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  final _session = SessionManager();
  final Set<String> _selectedApprovals = {};
  bool _isSelectionMode = false;
  String _sortBy = 'date';
  bool _sortAscending = false;
  final TextEditingController _searchController = TextEditingController();
  String _filterStatus = 'all';
  List<PendingApproval> _pendingApprovals = [];
  bool _isLoading = true;
  String? _error;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadApprovals();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!_isSelectionMode && mounted) {
        _loadApprovalsQuiet();
      }
    });
  }

  Future<void> _loadApprovalsQuiet() async {
    try {
      final data = await ApiService.getPendingApprovals();
      if (data['status'] == 'success' && mounted) {
        final list = data['pendingApprovals'] as List<dynamic>? ?? [];
        if (mounted) {
          setState(() {
            _pendingApprovals = list.map((e) => _parsePendingApproval(e as Map<String, dynamic>)).toList();
          });
        }
      }
    } catch (e) {
      // background poll silently fails
    }
  }

  Future<void> _loadApprovals() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getPendingApprovals();
      if (data['status'] == 'success' && mounted) {
        final list = data['pendingApprovals'] as List<dynamic>? ?? [];
        setState(() {
          _pendingApprovals = list.map((e) => _parsePendingApproval(e as Map<String, dynamic>)).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = data['message'] ?? 'Failed to load';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load pending approvals.';
          _isLoading = false;
        });
      }
    }
  }

  PendingApproval _parsePendingApproval(Map<String, dynamic> m) {
    final student = m['student'] as Map<String, dynamic>;
    final assessment = m['assessment'] as Map<String, dynamic>;
    final recs = (m['recommendations'] as List<dynamic>?) ?? [];
    final scoresRaw = (assessment['scores'] as List<dynamic>?) ?? [];
    final scores = scoresRaw.map((s) {
      final x = s as Map<String, dynamic>;
      return RIASECScore(
        type: RIASECType.fromCode(x['type']?.toString() ?? 'R'),
        score: (x['score'] as num?)?.toInt() ?? 0,
        percentage: (x['percentage'] as num?)?.toDouble() ?? 0,
      );
    }).toList();
    return PendingApproval(
      assessment: AssessmentResult(
        id: assessment['id']?.toString() ?? '',
        studentId: assessment['studentId']?.toString() ?? '',
        completedAt: assessment['completedAt'] != null
            ? DateTime.tryParse(assessment['completedAt'].toString()) ?? DateTime.now()
            : DateTime.now(),
        scores: scores,
        primaryType: RIASECType.fromCode(assessment['primaryType']?.toString() ?? 'R'),
        secondaryType: RIASECType.fromCode(assessment['secondaryType']?.toString() ?? 'I'),
        recommendedCourses: List<String>.from(assessment['recommendedCourses'] ?? []),
        status: assessment['status']?.toString() ?? 'pending',
        aiAnalysis: assessment['aiAnalysis']?.toString(),
      ),
      student: Student(
        id: student['id']?.toString() ?? '',
        name: student['name']?.toString() ?? '',
        email: student['email']?.toString() ?? '',
        studentNumber: student['studentNumber']?.toString() ?? '',
        course: student['course']?.toString(),
        yearLevel: (student['yearLevel'] as num?)?.toInt(),
      ),
      recommendations: recs.map((r) {
        final x = r as Map<String, dynamic>;
        final types = (x['matchingTypes'] as List<dynamic>?) ?? [];
        return CourseRecommendation(
          id: x['id']?.toString() ?? '',
          courseName: x['courseName']?.toString() ?? '',
          courseCode: x['courseCode']?.toString() ?? '',
          description: x['description']?.toString() ?? '',
          matchingTypes: types.map((t) => RIASECType.fromCode(t.toString())).toList(),
          matchScore: (x['matchScore'] as num?)?.toDouble() ?? 0,
        );
      }).toList(),
      submittedAt: m['submittedAt'] != null
          ? DateTime.tryParse(m['submittedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  RIASECScore _findScore(List<RIASECScore> scores, RIASECType type) {
    for (final s in scores) {
      if (s.type == type) return s;
    }
    return RIASECScore(type: type, score: 0, percentage: 0);
  }

  Future<void> _submitFeedback(int assessmentId, String action, {String? feedbackNotes}) async {
    if (_session.counselorId == null) return;
    await ApiService.submitFeedback(
      assessmentId: assessmentId,
      counselorId: _session.counselorId!,
      action: action,
      feedbackNotes: feedbackNotes,
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<PendingApproval> get _filteredAndSortedApprovals {
    var filtered = _pendingApprovals.where((approval) {
      // Search filter
      if (_searchController.text.isNotEmpty) {
        final searchTerm = _searchController.text.toLowerCase();
        final matchesSearch = approval.student.name.toLowerCase().contains(searchTerm) ||
            approval.student.studentNumber.toLowerCase().contains(searchTerm) ||
            approval.student.email.toLowerCase().contains(searchTerm);
        if (!matchesSearch) return false;
      }

      // Status filter
      if (_filterStatus == 'recent') {
        final hoursSinceSubmission = DateTime.now().difference(approval.submittedAt).inHours;
        return hoursSinceSubmission <= 24;
      }
      return true;
    }).toList();

    // Sorting
    filtered.sort((a, b) {
      int comparison = 0;
      switch (_sortBy) {
        case 'name':
          comparison = a.student.name.compareTo(b.student.name);
          break;
        case 'date':
          comparison = a.submittedAt.compareTo(b.submittedAt);
          break;
        case 'priority':
          // Priority based on time since submission (newer = higher priority)
          comparison = b.submittedAt.compareTo(a.submittedAt);
          break;
      }
      return _sortAscending ? comparison : -comparison;
    });

    return filtered;
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedApprovals.clear();
      }
    });
  }

  void _toggleSelection(String approvalId) {
    setState(() {
      if (_selectedApprovals.contains(approvalId)) {
        _selectedApprovals.remove(approvalId);
      } else {
        _selectedApprovals.add(approvalId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedApprovals.length == _filteredAndSortedApprovals.length) {
        _selectedApprovals.clear();
      } else {
        _selectedApprovals.clear();
        _selectedApprovals.addAll(_filteredAndSortedApprovals.map((a) => a.assessment.id));
      }
    });
  }

  Future<void> _bulkApprove() async {
    if (_selectedApprovals.isEmpty) return;
    final count = _selectedApprovals.length;
    final ids = _selectedApprovals.toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulk Approve'),
        content: Text('Approve $count recommendation(s)?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              for (final id in ids) {
                final aid = int.tryParse(id);
                if (aid != null) await _submitFeedback(aid, 'approved');
              }
              _selectedApprovals.clear();
              _isSelectionMode = false;
              _loadApprovals();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$count recommendation(s) approved'), backgroundColor: AppTheme.primaryPurple),
                );
              }
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  Future<void> _bulkReject() async {
    if (_selectedApprovals.isEmpty) return;
    final count = _selectedApprovals.length;
    final ids = _selectedApprovals.toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulk Reject'),
        content: Text('Reject $count recommendation(s)?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              for (final id in ids) {
                final aid = int.tryParse(id);
                if (aid != null) await _submitFeedback(aid, 'rejected');
              }
              _selectedApprovals.clear();
              _isSelectionMode = false;
              _loadApprovals();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$count recommendation(s) rejected'), backgroundColor: const Color(0xFFE53E3E)),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53E3E)),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredApprovals = _filteredAndSortedApprovals;
    
    return Scaffold(
      drawer: CounselorSidebar(currentRoute: '/guidance-counselor/pending-approvals'),
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedApprovals.length} selected')
            : const Text('Pending Course Recommendations'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              tooltip: 'Select All',
              onPressed: _selectAll,
            ),
            if (_selectedApprovals.isNotEmpty) ...[
              IconButton(
                icon: const Icon(Icons.check),
                tooltip: 'Bulk Approve',
                onPressed: _bulkApprove,
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Bulk Reject',
                onPressed: _bulkReject,
              ),
            ],
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Cancel Selection',
              onPressed: _toggleSelectionMode,
            ),
          ] else ...[
            IconButton(icon: const Icon(Icons.refresh), tooltip: 'Refresh', onPressed: _loadApprovals),
            IconButton(
              icon: const Icon(Icons.home),
              tooltip: 'Return to Main Menu',
              onPressed: () => context.go('/guidance-counselor/dashboard'),
            ),
            IconButton(
              icon: const Icon(Icons.checklist),
              tooltip: 'Bulk Actions',
              onPressed: _toggleSelectionMode,
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: AppTheme.error),
                        const SizedBox(height: 16),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadApprovals,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
        children: [
          // Search and Filter Bar
          Container(
            padding: const EdgeInsets.all(16.0),
            color: AppTheme.backgroundWhite,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by student name, ID, or email...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _sortBy,
                        decoration: const InputDecoration(
                          labelText: 'Sort By',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'date', child: Text('Date')),
                          DropdownMenuItem(value: 'name', child: Text('Student Name')),
                          DropdownMenuItem(value: 'priority', child: Text('Priority')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _sortBy = value ?? 'date';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                      onPressed: () {
                        setState(() {
                          _sortAscending = !_sortAscending;
                        });
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _filterStatus,
                        decoration: const InputDecoration(
                          labelText: 'Filter',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(value: 'recent', child: Text('Recent (24h)')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _filterStatus = value ?? 'all';
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bulk Actions Bar (when in selection mode)
          if (_isSelectionMode && _selectedApprovals.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppTheme.primaryPurple.withOpacity(0.1),
              child: Row(
                children: [
                  Text(
                    '${_selectedApprovals.length} selected',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _bulkApprove,
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _bulkReject,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE53E3E),
                    ),
                  ),
                ],
              ),
            ),

          // Approvals List
          Expanded(
            child: filteredApprovals.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 64,
                    color: AppTheme.primaryPurple,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No Pending Approvals',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All course recommendations have been reviewed',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: filteredApprovals.length,
              itemBuilder: (context, index) {
                final approval = filteredApprovals[index];
                final isSelected = _selectedApprovals.contains(approval.assessment.id);
                
                final cardContent = Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: isSelected ? 4 : 2,
                  color: isSelected ? AppTheme.primaryPurple.withOpacity(0.05) : null,
                  child: ExpansionTile(
                    initiallyExpanded: index == 0 && !_isSelectionMode,
                    leading: _isSelectionMode
                        ? Checkbox(
                            value: isSelected,
                            onChanged: (value) => _toggleSelection(approval.assessment.id),
                          )
                        : CircleAvatar(
                            backgroundColor: const Color.fromARGB(255, 238, 140, 11).withOpacity(0.1),
                            child: Icon(
                              Icons.pending,
                              color: const Color.fromARGB(255, 238, 140, 11),
                            ),
                          ),
                    title: Text(
                      approval.student.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ID: ${approval.student.studentNumber}'),
                        Text(
                          'Submitted: ${DateFormat('MMM dd, yyyy • hh:mm a').format(approval.submittedAt)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        if (_isSelectionMode && isSelected)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Chip(
                              label: const Text('Selected', style: TextStyle(fontSize: 10)),
                              backgroundColor: AppTheme.primaryPurple.withOpacity(0.2),
                              labelStyle: TextStyle(
                                color: AppTheme.primaryPurple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // RIASEC Assessment Overview
                            _buildRIASECOverview(approval.assessment),
                            const SizedBox(height: 24),
                            
                            // Recommended Courses (Top 3)
                            Text(
                              'Top 3 AI Recommended Courses',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...approval.recommendations.take(3).map((rec) => _buildCourseCard(rec, approval.assessment)),
                            const SizedBox(height: 16),
                            
                            // AI Counselor Insights
                            if (approval.assessment.aiAnalysis != null && approval.assessment.aiAnalysis!.isNotEmpty) ...[
                              Text(
                                '✨ AI Counselor Insights',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryPurple,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryPurple.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.primaryPurple.withOpacity(0.1)),
                                ),
                                child: Text(
                                  approval.assessment.aiAnalysis!,
                                  style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            
                            // Action Buttons
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _showRejectDialog(context, approval),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Reject'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFE53E3E),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _approveRecommendation(approval),
                                    icon: const Icon(Icons.check),
                                    label: const Text('Approve'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

                // Wrap in GestureDetector if in selection mode
                return _isSelectionMode
                    ? GestureDetector(
                        onTap: () => _toggleSelection(approval.assessment.id),
                        child: cardContent,
                      )
                    : cardContent;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRIASECOverview(AssessmentResult assessment) {
    return Card(
      color: AppTheme.primaryPurple.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.assessment, color: AppTheme.primaryPurple),
                const SizedBox(width: 8),
                Text(
                  'RIASEC Assessment Overview',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildTypeScore(
                    assessment.primaryType,
                    _findScore(assessment.scores, assessment.primaryType),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildTypeScore(
                    assessment.secondaryType,
                    _findScore(assessment.scores, assessment.secondaryType),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'All RIASEC Scores',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ...assessment.scores.map((score) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: Text(
                      '${score.type.code} - ${score.type.name}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: score.percentage / 100,
                      backgroundColor: AppTheme.dividerColor,
                      valueColor: AlwaysStoppedAnimation<Color>(_getTypeColor(score.type)),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${score.score}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _getTypeColor(score.type),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeScore(RIASECType type, RIASECScore score) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: _getTypeColor(type).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            type.code,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _getTypeColor(type),
            ),
          ),
          Text(
            type.name,
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            '${score.score}%',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _getTypeColor(type),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(CourseRecommendation recommendation, AssessmentResult assessment) {
    final matchingTypesList = recommendation.matchingTypes;
    final primaryMatch = matchingTypesList.contains(assessment.primaryType);
    final secondaryMatch = matchingTypesList.contains(assessment.secondaryType);
    
    String reason;
    if (primaryMatch && secondaryMatch) {
      reason = 'This course matches both your primary (${assessment.primaryType.name}) and secondary (${assessment.secondaryType.name}) RIASEC types, making it an excellent fit for your interests and personality.';
    } else if (primaryMatch) {
      reason = 'This course aligns with your primary RIASEC type (${assessment.primaryType.name}), which indicates strong compatibility with your core interests and strengths.';
    } else if (secondaryMatch) {
      reason = 'This course corresponds to your secondary RIASEC type (${assessment.secondaryType.name}), complementing your primary interests.';
    } else {
      reason = 'This course matches your RIASEC profile through ${matchingTypesList.map((t) => t.name).join(", ")} types.';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryPurple.withOpacity(0.1),
          child: Icon(
            Icons.school,
            color: AppTheme.primaryPurple,
          ),
        ),
        title: Text(
          recommendation.courseName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(recommendation.courseCode),
            Text(
              recommendation.description,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Chip(
                  label: Text(
                    'Match: ${(recommendation.matchScore * 100).toInt()}%',
                    style: const TextStyle(fontSize: 10),
                  ),
                  backgroundColor: const Color.fromARGB(255, 62, 229, 70).withOpacity(0.1),
                  labelStyle: TextStyle(
                    color: const Color.fromARGB(255, 62, 229, 70),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                ...recommendation.matchingTypes.map((type) => Chip(
                  label: Text(
                    type.code,
                    style: const TextStyle(fontSize: 10),
                  ),
                  backgroundColor: _getTypeColor(type).withOpacity(0.1),
                  labelStyle: TextStyle(
                    color: _getTypeColor(type),
                  ),
                )),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why this course matches:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  reason,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(RIASECType type) {
    switch (type) {
      case RIASECType.realistic:
        return const Color(0xFFE53E3E);
      case RIASECType.investigative:
        return const Color.fromARGB(255, 32, 81, 230);
      case RIASECType.artistic:
        return AppTheme.primaryPurple;
      case RIASECType.social:
        return const Color.fromARGB(255, 33, 212, 17);
      case RIASECType.enterprising:
        return AppTheme.primaryYellow;
      case RIASECType.conventional:
        return const Color.fromARGB(255, 244, 133, 6);
    }
  }

  void _approveRecommendation(PendingApproval approval) {
    final assessmentId = int.tryParse(approval.assessment.id);
    if (assessmentId == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Recommendation'),
        content: const Text(
          'This will approve the course recommendations and notify the student. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _submitFeedback(assessmentId, 'approved');
              _loadApprovals();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Recommendation approved successfully'),
                    backgroundColor: Color(0xFF27AE60),
                  ),
                );
              }
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, PendingApproval approval) {
    final assessmentId = int.tryParse(approval.assessment.id);
    if (assessmentId == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Recommendation'),
        content: const Text('Are you sure you want to reject this assessment?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _submitFeedback(assessmentId, 'rejected');
              _loadApprovals();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Recommendation rejected'),
                    backgroundColor: Color(0xFFE53E3E),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53E3E)),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

}
