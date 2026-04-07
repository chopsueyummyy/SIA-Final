import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
  };

  // ── AUTH ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> loginStudent(
      String studentId, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: _headers,
      body: jsonEncode({
        'role': 'student',
        'student_id': studentId,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> loginCounselor(
      String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: _headers,
      body: jsonEncode({
        'role': 'guidance_counselor',
        'email': email,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> registerStudent({
    required String studentId,
    required String firstName,
    required String lastName,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register.php'),
      headers: _headers,
      body: jsonEncode({
        'student_id': studentId,
        'first_name': firstName,
        'last_name': lastName,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }

  // ── STUDENT FLOW ──────────────────────────────────────
  static Future<Map<String, dynamic>> savePersonalInfo(
      Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/save_personal_info.php'),
      headers: _headers,
      body: jsonEncode(data),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> sendChatMessage(
      List<Map<String, String>> history) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat_bot.php'),
      headers: _headers,
      body: jsonEncode({'history': history}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> startAssessment(
      String studentId, int piId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/start_assessment.php'),
      headers: _headers,
      body: jsonEncode({'studentId': studentId, 'piId': piId}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getQuestions() async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_questions.php'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  static Future<void> updateLiveSession(
      int assessmentId, int currentQuestion, int duration) async {
    await http.post(
      Uri.parse('$baseUrl/update_live_session.php'),
      headers: _headers,
      body: jsonEncode({
        'assessmentId': assessmentId,
        'currentQuestion': currentQuestion,
        'duration': duration,
      }),
    );
  }

  static Future<Map<String, dynamic>> submitAssessment(
      int assessmentId, List<Map<String, dynamic>> answers) async {
    final response = await http.post(
      Uri.parse('$baseUrl/submit_assessment.php'),
      headers: _headers,
      body: jsonEncode({
        'assessmentId': assessmentId,
        'answers': answers,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getStudentHistory(String studentId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_student_history.php?studentId=$studentId'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getResults(int assessmentId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_results.php?assessmentId=$assessmentId'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  // ── COUNSELOR ─────────────────────────────────────────
  static Future<Map<String, dynamic>> getLiveSessions() async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_live_sessions.php'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getPendingApprovals() async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_pending_approvals.php'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> submitFeedback({
    required int assessmentId,
    required int counselorId,
    required String action,
    String? feedbackNotes,
    int? rating,
    String? comment,
    int? modifiedCourseId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/submit_feedback.php'),
      headers: _headers,
      body: jsonEncode({
        'assessmentId': assessmentId,
        'counselorId': counselorId,
        'action': action,
        'feedbackNotes': feedbackNotes,
        'rating': rating,
        'comment': comment,
        'modifiedCourseId': modifiedCourseId,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getStudentRecords({
    String status = 'all',
    String gradeLevel = 'all',
    String strand = 'all',
    String dominantType = 'all',
    String dateFrom = '',
    String dateTo = '',
    String search = '',
  }) async {
    final uri = Uri.parse('$baseUrl/get_student_records.php').replace(
      queryParameters: {
        'status': status,
        'gradeLevel': gradeLevel,
        'strand': strand,
        'dominantType': dominantType,
        'dateFrom': dateFrom,
        'dateTo': dateTo,
        'search': search,
      },
    );
    final response = await http.get(uri, headers: _headers);
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getDashboardStats(
      String filter) async {
    final response = await http.get(
      Uri.parse('$baseUrl/get_dashboard_stats.php?filter=$filter'),
      headers: _headers,
    );
    return jsonDecode(response.body);
  }
}