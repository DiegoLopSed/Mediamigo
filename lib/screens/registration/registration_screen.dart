//* Registro en dos pasos: datos del paciente y del familiar a cargo.
//? Dependencias: flutter/material, AuthService, VerificationScreen.
//! _saveAndContinue(): persiste cuenta local y abre verificación por SMS.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/family_relations.dart';
import '../../core/constants/spacing.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/accessible_text_field.dart';
import '../../widgets/mexico_phone_field.dart';
import '../../widgets/step_progress_bar.dart';
import '../onboarding/onboarding_pillbox_screen.dart';
import '../verification/verification_screen.dart';

enum _AgeInputMode { edad, fechaNacimiento }

//* Registro inicial: datos del paciente y del familiar a cargo.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _pageController = PageController();
  final _patientFormKey = GlobalKey<FormState>();
  final _familyFormKey = GlobalKey<FormState>();

  int _currentStep = 0;

  //* Paso 1 — datos del paciente
  final _patientNameController = TextEditingController();
  final _patientAgeController = TextEditingController();
  final _patientBirthDateController = TextEditingController();
  final _patientConditionsController = TextEditingController();
  _AgeInputMode _ageMode = _AgeInputMode.edad;
  DateTime? _birthDate;

  //* Paso 2 — cuenta del familiar a cargo
  final _familyNameController = TextEditingController();
  String? _selectedRelation;
  final _familyPhoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  static const _stepLabels = ['Paciente', 'Familiar'];

  @override
  void dispose() {
    _pageController.dispose();
    _patientNameController.dispose();
    _patientAgeController.dispose();
    _patientBirthDateController.dispose();
    _patientConditionsController.dispose();
    _familyNameController.dispose();
    _familyPhoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 70),
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Fecha de nacimiento del paciente',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(1.2),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _patientBirthDateController.text =
            '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';
      });
    }
  }

  String? _validatePatientAge() {
    if (_ageMode == _AgeInputMode.edad) {
      return Validators.age(_patientAgeController.text);
    } else if (_birthDate == null) {
      return 'Seleccione la fecha de nacimiento';
    }
    return null;
  }

  int? _patientAgeValue() {
    if (_ageMode == _AgeInputMode.edad) {
      return int.tryParse(_patientAgeController.text.trim());
    }
    final now = DateTime.now();
    int age = now.year - _birthDate!.year;
    if (now.month < _birthDate!.month ||
        (now.month == _birthDate!.month && now.day < _birthDate!.day)) {
      age--;
    }
    return age;
  }

  String? _birthDateValue() {
    if (_ageMode == _AgeInputMode.fechaNacimiento && _birthDate != null) {
      return _birthDate!.toIso8601String().split('T').first;
    }
    return null;
  }

  bool _validatePatientStep() {
    if (!(_patientFormKey.currentState?.validate() ?? false)) {
      return false;
    }
    final ageError = _validatePatientAge();
    if (ageError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ageError, style: const TextStyle(fontSize: 18)),
          backgroundColor: AppTheme.error,
        ),
      );
      return false;
    }
    return true;
  }

  void _goToFamilyStep() {
    if (!_validatePatientStep()) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    setState(() => _currentStep = 1);
  }

  void _goBackToPatient() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    setState(() => _currentStep = 0);
  }

  //* Verificación SMS del teléfono antes de persistir en SQLite.
  void _completeRegistration() {
    if (!(_familyFormKey.currentState?.validate() ?? false)) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerificationScreen(
          phone: _familyPhoneController.text.trim(),
          onVerified: _saveAndContinue,
        ),
      ),
    );
  }

  //! Tras OTP válido: registra → oferta de pastillero → tutorial.
  Future<void> _saveAndContinue() async {
    final result = await AuthService.instance.register(
      patientName: _patientNameController.text,
      patientAge: _patientAgeValue(),
      birthDate: _birthDateValue(),
      conditions: _patientConditionsController.text,
      familyName: _familyNameController.text,
      familyRelation: _selectedRelation!,
      phone: _familyPhoneController.text,
      password: _passwordController.text,
      phoneVerified: true,
    );

    await DatabaseService.instance.updateFamilyVerification(
      familyId: result.familyId,
      phoneVerified: true,
    );

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const OnboardingPillboxScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        automaticallyImplyLeading: false,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, size: 32),
                onPressed: _goBackToPatient,
                tooltip: 'Atrás',
              )
            : IconButton(
                icon: const Icon(Icons.arrow_back, size: 32),
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Volver',
              ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: StepProgressBar(
                currentStep: _currentStep,
                totalSteps: 2,
                labels: _stepLabels,
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildPatientStep(),
                  _buildFamilyStep(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _patientFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Datos del paciente',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Persona que usará el pastillero',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AccessibleTextField(
              label: 'Nombre completo',
              controller: _patientNameController,
              hint: 'Ej: María García López',
              validator: (v) => Validators.name(v, 'el nombre completo'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 24),
            Text('Edad o fecha de nacimiento', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 12),
            SegmentedButton<_AgeInputMode>(
              segments: const [
                ButtonSegment(
                  value: _AgeInputMode.edad,
                  label: Text('Edad', style: TextStyle(fontSize: 18)),
                ),
                ButtonSegment(
                  value: _AgeInputMode.fechaNacimiento,
                  label: Text('Fecha', style: TextStyle(fontSize: 18)),
                ),
              ],
              selected: {_ageMode},
              onSelectionChanged: (set) {
                setState(() => _ageMode = set.first);
              },
              style: ButtonStyle(
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_ageMode == _AgeInputMode.edad)
              AccessibleTextField(
                label: 'Edad (años)',
                controller: _patientAgeController,
                hint: 'Ej: 72',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
              )
            else
              AccessibleTextField(
                label: 'Fecha de nacimiento',
                controller: _patientBirthDateController,
                hint: 'Toque para elegir fecha',
                readOnly: true,
                onTap: _pickBirthDate,
                suffixIcon: const Icon(Icons.calendar_today, size: 28),
              ),
            const SizedBox(height: 24),
            AccessibleTextField(
              label: 'Condiciones relevantes (opcional)',
              controller: _patientConditionsController,
              hint: 'Ej: diabetes, hipertensión',
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _goToFamilyStep,
              child: const Text('Siguiente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFamilyStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _familyFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cuenta del familiar',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Verificaremos su teléfono por SMS.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AccessibleTextField(
              label: 'Nombre del familiar',
              controller: _familyNameController,
              validator: (v) => Validators.name(v, 'el nombre del familiar'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 20),
            Semantics(
              label: 'Relación con el paciente',
              child: DropdownButtonFormField<String>(
                key: ValueKey(_selectedRelation),
                initialValue: _selectedRelation,
                isExpanded: true,
                style: const TextStyle(fontSize: 20, color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Relación con el paciente',
                ),
                hint: const Text(
                  'Seleccione una opción',
                  style: TextStyle(fontSize: 20),
                ),
                items: FamilyRelations.options
                    .map(
                      (relation) => DropdownMenuItem(
                        value: relation,
                        child: Text(
                          relation,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedRelation = value),
                validator: (value) =>
                    value == null ? 'Seleccione la relación con el paciente' : null,
              ),
            ),
            const SizedBox(height: 20),
            MexicoPhoneField(controller: _familyPhoneController),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Este teléfono será su contacto de emergencia y acceso a la cuenta.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            AccessibleTextField(
              label: 'Contraseña',
              controller: _passwordController,
              obscureText: _obscurePassword,
              validator: Validators.password,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                  size: 28,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            const SizedBox(height: 20),
            AccessibleTextField(
              label: 'Confirmar contraseña',
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              validator: (v) => Validators.confirmPassword(v, _passwordController.text),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                  size: 28,
                ),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _completeRegistration,
              child: const Text('Crear cuenta'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _goBackToPatient,
              child: const Text('Atrás'),
            ),
          ],
        ),
      ),
    );
  }
}
