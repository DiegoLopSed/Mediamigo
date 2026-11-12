//* Edición de datos del paciente, teléfono de cuenta y contraseña.
import 'package:flutter/material.dart';

import '../../constants/family_relations.dart';
import '../../core/constants/spacing.dart';
import '../../models/account_profile.dart';
import '../../presentation/widgets/layout/standard_page_scaffold.dart';
import '../../services/database_service.dart';
import '../../services/profile_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/accessible_text_field.dart';
import '../../widgets/mexico_phone_field.dart';
import '../verification/verification_screen.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _patientNameController = TextEditingController();
  final _patientAgeController = TextEditingController();
  final _patientConditionsController = TextEditingController();
  final _familyNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedRelation;
  AccountProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  bool _showPasswordSection = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _patientNameController.dispose();
    _patientAgeController.dispose();
    _patientConditionsController.dispose();
    _familyNameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileService.instance.getCurrentProfile();
    if (!mounted) return;
    if (profile == null) {
      setState(() => _loading = false);
      return;
    }

    _profile = profile;
    _patientNameController.text = profile.patient.name;
    if (profile.patient.age != null) {
      _patientAgeController.text = profile.patient.age.toString();
    }
    _patientConditionsController.text = profile.patient.conditions ?? '';
    _familyNameController.text = profile.familyMember.name;
    _selectedRelation = profile.familyMember.relation;
    _phoneController.text = profile.familyMember.phone;

    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_profile == null || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    int? age;
    final ageText = _patientAgeController.text.trim();
    if (ageText.isNotEmpty) {
      age = int.tryParse(ageText);
      if (age == null || age < 1 || age > 130) {
        setState(() => _saving = false);
        _showSnack('Edad no válida', isError: true);
        return;
      }
    }

    final result = await ProfileService.instance.updateProfile(
      current: _profile!,
      patientName: _patientNameController.text,
      patientAge: age,
      birthDate: _profile!.patient.birthDate,
      conditions: _patientConditionsController.text,
      familyName: _familyNameController.text,
      familyRelation: _selectedRelation!,
      phone: _phoneController.text,
      currentPassword: _currentPasswordController.text.isEmpty
          ? null
          : _currentPasswordController.text,
      newPassword: _newPasswordController.text.isEmpty
          ? null
          : _newPasswordController.text,
      confirmPassword: _confirmPasswordController.text.isEmpty
          ? null
          : _confirmPasswordController.text,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (!result.success) {
      _showSnack(result.message ?? 'No se pudo guardar', isError: true);
      return;
    }

    _showSnack('Perfil actualizado correctamente');
    Navigator.of(context).pop(true);
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 18)),
        backgroundColor: isError ? AppTheme.error : AppTheme.accent,
      ),
    );
  }

  Future<void> _openPhoneVerification() async {
    if (_profile == null) return;

    final contact = _phoneController.text.trim();
    if (contact.length != 10) {
      _showSnack('Ingrese un teléfono de 10 dígitos', isError: true);
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VerificationScreen(
          phone: contact,
          onVerified: () async {
            await DatabaseService.instance.updateFamilyVerification(
              familyId: _profile!.familyMember.id!,
              phoneVerified: true,
            );
            if (!mounted) return;
            Navigator.of(context).pop();
            await _loadProfile();
            _showSnack('Teléfono verificado correctamente');
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const StandardPageScaffold(
        title: 'Configuración',
        centerBody: true,
        body: CircularProgressIndicator(strokeWidth: 4),
      );
    }

    if (_profile == null) {
      return const StandardPageScaffold(
        title: 'Configuración',
        centerBody: true,
        body: Text('Perfil no disponible', style: TextStyle(fontSize: 20)),
      );
    }

    return StandardPageScaffold(
      title: 'Configuración',
      scrollable: true,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionTitle('Datos del paciente'),
            AccessibleTextField(
              label: 'Nombre del paciente',
              controller: _patientNameController,
              validator: (v) => v == null || v.trim().length < 2
                  ? 'Ingrese el nombre del paciente'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AccessibleTextField(
              label: 'Edad (opcional)',
              controller: _patientAgeController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            AccessibleTextField(
              label: 'Condiciones médicas (opcional)',
              controller: _patientConditionsController,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionTitle('Teléfono de la cuenta'),
            AccessibleTextField(
              label: 'Su nombre',
              controller: _familyNameController,
              validator: (v) => v == null || v.trim().length < 2
                  ? 'Ingrese su nombre'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: ValueKey(_selectedRelation),
              initialValue: _selectedRelation,
              decoration: const InputDecoration(labelText: 'Parentesco'),
              style: const TextStyle(fontSize: 20, color: AppTheme.textPrimary),
              items: FamilyRelations.options
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedRelation = v),
              validator: (v) => v == null ? 'Seleccione parentesco' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            MexicoPhoneField(controller: _phoneController),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Este teléfono es su acceso, contacto de emergencia y destino de alertas.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            if (!_profile!.familyMember.phoneVerified) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.error),
                ),
                child: Text(
                  'Teléfono sin verificar. Si lo cambió, verifíquelo por SMS.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _openPhoneVerification,
                icon: const Icon(Icons.sms, size: 28),
                label: const Text('Verificar teléfono'),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _showPasswordSection = !_showPasswordSection),
              icon: Icon(_showPasswordSection ? Icons.expand_less : Icons.lock),
              label: Text(
                _showPasswordSection
                    ? 'Ocultar cambio de contraseña'
                    : 'Cambiar contraseña',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            if (_showPasswordSection) ...[
              const SizedBox(height: AppSpacing.sm),
              AccessibleTextField(
                label: 'Contraseña actual',
                controller: _currentPasswordController,
                obscureText: true,
              ),
              const SizedBox(height: AppSpacing.md),
              AccessibleTextField(
                label: 'Nueva contraseña',
                controller: _newPasswordController,
                obscureText: true,
              ),
              const SizedBox(height: AppSpacing.md),
              AccessibleTextField(
                label: 'Confirmar nueva contraseña',
                controller: _confirmPasswordController,
                obscureText: true,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Guardar cambios'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}
