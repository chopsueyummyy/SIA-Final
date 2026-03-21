import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/student_sidebar.dart';

class StudentDetailsForm extends StatefulWidget {
  const StudentDetailsForm({super.key});

  @override
  State<StudentDetailsForm> createState() => _StudentDetailsFormState();
}

class _StudentDetailsFormState extends State<StudentDetailsForm> {
  final _session = SessionManager();
  final _formKey = GlobalKey<FormState>();
  final _firstNameController   = TextEditingController();
  final _lastNameController    = TextEditingController();
  final _middleNameController  = TextEditingController();
  final _suffixController      = TextEditingController();
  final _emailController       = TextEditingController();
  final _ageController         = TextEditingController();

  DateTime? _birthdate;
  String?   _gender;
  String?   _strand;
  String?   _gradeLevel;
  bool      _isSubmitting = false;

  final _genderOptions = ['Male', 'Female', 'Other', 'Prefer not to say'];
  final _strandOptions = [
    'STEM (Science, Technology, Engineering, Mathematics)',
    'ABM (Accountancy, Business, Management)',
    'HUMSS (Humanities and Social Sciences)',
    'GAS (General Academic Strand)',
    'TVL (Technical-Vocational-Livelihood)',
    'ICT (Information and Communications Technology)',
    'Arts and Design',
    'Not Applicable',
  ];
  final _gradeLevelOptions = ['Grade 11', 'Grade 12'];

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _suffixController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthdate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 16)),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _birthdate = picked;
        final age = DateTime.now().difference(picked).inDays ~/ 365;
        _ageController.text = age.toString();
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_birthdate == null) {
      _snack('Please select your birthdate');
      return;
    }
    if (_gender == null) { _snack('Please select your gender'); return; }
    if (_strand == null) { _snack('Please select your strand'); return; }
    if (_gradeLevel == null) { _snack('Please select your grade level'); return; }

    setState(() => _isSubmitting = true);

    try {
      // Step 1: Save personal info
      final piData = await ApiService.savePersonalInfo({
        'studentId':  _session.studentId,
        'firstName':  _firstNameController.text.trim(),
        'lastName':   _lastNameController.text.trim(),
        'middleName': _middleNameController.text.trim().isEmpty ? null : _middleNameController.text.trim(),
        'suffix':     _suffixController.text.trim().isEmpty ? null : _suffixController.text.trim(),
        'birthdate':  '${_birthdate!.year}-${_birthdate!.month.toString().padLeft(2,'0')}-${_birthdate!.day.toString().padLeft(2,'0')}',
        'age':        int.parse(_ageController.text),
        'gender':     _gender,
        'strand':     _strand,
        'gradeLevel': _gradeLevel,
        'email':      _emailController.text.trim(),
      });

      if (piData['status'] != 'success') throw Exception(piData['message']);
      _session.currentPiId = piData['piId'];

      // Step 2: Start assessment
      final asmData = await ApiService.startAssessment(
        _session.studentId!,
        _session.currentPiId!,
      );

      if (asmData['status'] != 'success') throw Exception(asmData['message']);
      _session.currentAssessmentId = asmData['assessmentId'];

      if (mounted) context.go('/student/assessment-instructions');
    } catch (e) {
      _snack('Error: $e');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: StudentSidebar(currentRoute: '/student/assessment'),
      appBar: AppBar(
        title: const Text('Student Information'),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Card(
                color: AppTheme.primaryPurple.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: AppTheme.primaryPurple, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Information Required',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Please fill in all fields. Use your school email for result notifications.',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              _field(_firstNameController, 'First Name *', Icons.person,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              _field(_lastNameController, 'Last Name *', Icons.person,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              _field(_middleNameController, 'Middle Name (Optional)', Icons.person_outline),
              const SizedBox(height: 16),
              _field(_suffixController, 'Suffix (Optional)', Icons.text_fields,
                  hint: 'e.g., Jr., Sr., II'),
              const SizedBox(height: 16),

              _field(_emailController, 'School Email *', Icons.email,
                  hint: 'e.g., student@yourschool.edu',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'School email is required';
                    final email = v.trim();
                    if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(email)) {
                      return 'Please enter a valid school email address';
                    }
                    return null;
                  }),
              const SizedBox(height: 16),

              // Birthdate
              InkWell(
                onTap: _selectBirthdate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Birthdate *',
                    prefixIcon: const Icon(Icons.calendar_today),
                    suffixIcon: _birthdate != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() {
                              _birthdate = null;
                              _ageController.clear();
                            }),
                          )
                        : null,
                  ),
                  child: Text(
                    _birthdate != null
                        ? '${_birthdate!.day}/${_birthdate!.month}/${_birthdate!.year}'
                        : 'Select your birthdate',
                    style: TextStyle(
                      color: _birthdate != null ? AppTheme.textPrimary : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _field(_ageController, 'Age *', Icons.cake,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final a = int.tryParse(v ?? '');
                    if (a == null || a < 10 || a > 100) return 'Enter a valid age';
                    return null;
                  }),
              const SizedBox(height: 16),

              _dropdown('Gender *', Icons.person_outline, _gender, _genderOptions,
                  (v) => setState(() => _gender = v)),
              const SizedBox(height: 16),

              _dropdown('Strand *', Icons.school, _strand, _strandOptions,
                  (v) => setState(() => _strand = v)),
              const SizedBox(height: 16),

              _dropdown('Grade Level *', Icons.grade, _gradeLevel, _gradeLevelOptions,
                  (v) => setState(() => _gradeLevel = v)),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: _isSubmitting
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Continue to Assessment'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/student/dashboard'),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Return to Dashboard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    );
  }

  Widget _dropdown(
    String label,
    IconData icon,
    String? value,
    List<String> options,
    void Function(String?) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      hint: Text('Select $label'),
      items: options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
      onChanged: onChanged,
      validator: (v) => v == null || v.isEmpty ? 'Please select $label' : null,
    );
  }
}