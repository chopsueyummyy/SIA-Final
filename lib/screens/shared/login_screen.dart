import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../theme/app_theme.dart';
import '../../widgets/support_chat_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _primaryController = TextEditingController();
  final _passwordController = TextEditingController();
  String _userType = 'student';
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void dispose() {
    _primaryController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final Map<String, dynamic> data;
      if (_userType == 'student') {
        data = await ApiService.loginStudent(
          _primaryController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        data = await ApiService.loginCounselor(
          _primaryController.text.trim(),
          _passwordController.text.trim(),
        );
      }

      if (data['status'] == 'success') {
        if (!mounted) return;

        final session = SessionManager();

        if (_userType == 'student') {
          session.setStudent({
            'studentId':   data['studentId']?.toString(),
            'firstName':   data['firstName'],
            'lastName':    data['lastName'],
            'hasApproved': data['hasApproved'],
            'assessmentStatus': data['assessmentStatus'],
            'assessmentId': data['assessmentId'],
          });
          context.go('/student/dashboard');
        } else {
          session.setCounselor({
            'counselorId': data['counselorId'],
            'firstName':   data['firstName'],
            'lastName':    data['lastName'],
          });
          context.go('/guidance-counselor/dashboard');
        }
      } else {
        setState(() => _errorMessage = data['message'] ?? 'Login failed');
      }
    } catch (e) {
      setState(() => _errorMessage = 'Could not connect. Is XAMPP/WAMP running? Check lib/config/api_config.dart');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          Image.asset(
            'assets/images/login_bg.jpg',
            fit: BoxFit.cover,
            color: Colors.black.withOpacity(0.4), // Darken the image slightly for contrast
            colorBlendMode: BlendMode.darken,
          ),
          
          // Login Form
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420), // Slightly wider
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.white.withOpacity(0.9), // Glass-like background
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.school,
                          size: 64,
                          color: AppTheme.primaryPurple,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'RIASEC Assessment',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Career Assessment System',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 32),

                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'student',
                              label: Text('Student'),
                              icon: Icon(Icons.person),
                            ),
                            ButtonSegment(
                              value: 'guidance_counselor',
                              label: Text('Counselor'),
                              icon: Icon(Icons.psychology),
                            ),
                          ],
                          selected: {_userType},
                          onSelectionChanged: (Set<String> newSelection) {
                            setState(() {
                              _userType = newSelection.first;
                              _primaryController.clear();
                              _errorMessage = '';
                            });
                          },
                        ),
                        const SizedBox(height: 24),

                        TextFormField(
                          controller: _primaryController,
                          decoration: InputDecoration(
                            labelText: _userType == 'student' ? 'Student ID' : 'Email',
                            prefixIcon: Icon(
                              _userType == 'student' ? Icons.badge : Icons.email,
                            ),
                          ),
                          keyboardType: _userType == 'student'
                              ? TextInputType.text
                              : TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return _userType == 'student'
                                  ? 'Please enter your Student ID'
                                  : 'Please enter your email';
                            }
                            if (_userType == 'guidance_counselor' && !value.contains('@')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _passwordController,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock),
                          ),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),

                        if (_errorMessage.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              _errorMessage,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        const SizedBox(height: 16),

                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ElevatedButton(
                                    onPressed: _handleLogin,
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                    ),
                                    child: const Text('Login'),
                                  ),
                                  if (_userType == 'student') ...[
                                    const SizedBox(height: 12),
                                    TextButton(
                                      onPressed: () => context.go('/register'),
                                      child: RichText(
                                        text: TextSpan(
                                          text: 'Don\'t have an account? ',
                                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                                          children: [
                                            TextSpan(
                                              text: 'Register here',
                                              style: TextStyle(color: AppTheme.primaryPurple, fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: const SupportChatWidget(),
    );
  }
}