//* Formulario para agregar un medicamento al paciente actual.
//? Dependencias: DatabaseService, InputSanitizer, Validators.
//! _save(): inserta en SQLite y devuelve el medicamento a HomeScreen.
import 'package:flutter/material.dart';

import '../../models/medication.dart';
import '../../presentation/widgets/device/compartment_picker.dart';
import '../../services/database_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/input_sanitizer.dart';
import '../../utils/validators.dart';
import '../../widgets/accessible_text_field.dart';

//* Formulario de alta de medicamento para el paciente actual.
class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key, required this.patientId});

  final int patientId;

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _notesController = TextEditingController();
  String? _compartmentLetter;
  Map<String, String> _occupied = {};
  bool _loadingOccupancy = true;
  bool _saving = false;
  String? _compartmentError;

  @override
  void initState() {
    super.initState();
    _loadOccupied();
  }

  Future<void> _loadOccupied() async {
    final occupied = await DatabaseService.instance.getOccupiedCompartments(
      widget.patientId,
    );
    if (!mounted) return;
    setState(() {
      _occupied = occupied;
      _loadingOccupancy = false;
      if (_compartmentLetter != null &&
          occupied.containsKey(_compartmentLetter)) {
        _compartmentLetter = null;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onCompartmentSelected(String? letter) {
    setState(() {
      _compartmentLetter = letter;
      _compartmentError = null;
      if (letter != null && _occupied.containsKey(letter)) {
        _compartmentError =
            'La casilla $letter ya está con «${_occupied[letter]}». Elija otra.';
        _compartmentLetter = null;
      }
    });
  }

  //! Inserta en SQLite y devuelve el medicamento guardado a HomeScreen.
  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final letter = _compartmentLetter?.trim().toUpperCase();
    if (letter != null && letter.isNotEmpty) {
      final taken = await DatabaseService.instance.findMedicationByCompartment(
        patientId: widget.patientId,
        letter: letter,
      );
      if (taken != null) {
        if (!mounted) return;
        setState(() {
          _compartmentError =
              'La casilla $letter ya está asignada a «${taken.name}».';
          _compartmentLetter = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _compartmentError!,
              style: const TextStyle(fontSize: 17),
            ),
            backgroundColor: AppTheme.error,
          ),
        );
        await _loadOccupied();
        return;
      }
    }

    setState(() => _saving = true);

    final medication = Medication(
      patientId: widget.patientId,
      name: InputSanitizer.sanitizeMedicationName(_nameController.text),
      dosage: _dosageController.text.trim().isEmpty
          ? null
          : InputSanitizer.sanitizeText(_dosageController.text, maxLength: 100),
      notes: _notesController.text.trim().isEmpty
          ? null
          : InputSanitizer.sanitizeText(_notesController.text, maxLength: 300),
      compartmentLetter: letter,
      createdAt: DateTime.now(),
    );

    try {
      final id = await DatabaseService.instance.insertMedication(medication);
      if (!mounted) return;
      setState(() => _saving = false);

      final saved = Medication(
        id: id,
        patientId: medication.patientId,
        name: medication.name,
        dosage: medication.dosage,
        notes: medication.notes,
        compartmentLetter: medication.compartmentLetter,
        createdAt: medication.createdAt,
      );

      Navigator.of(context).pop(saved);
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _compartmentError = e.message;
        _compartmentLetter = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message, style: const TextStyle(fontSize: 17)),
          backgroundColor: AppTheme.error,
        ),
      );
      await _loadOccupied();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo guardar. Revise la casilla e intente de nuevo.',
            style: TextStyle(fontSize: 17),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
      await _loadOccupied();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar medicamento')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.medication_liquid,
                  size: AppTheme.iconSize,
                  color: AppTheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Nuevo medicamento',
                  style: Theme.of(context).textTheme.headlineLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Use un nombre claro, por ejemplo: "Aspirina 100 mg"',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                AccessibleTextField(
                  label: 'Nombre del medicamento',
                  controller: _nameController,
                  hint: 'Ej: Metformina 500 mg',
                  validator: Validators.medicationName,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 20),
                AccessibleTextField(
                  label: 'Dosis (opcional)',
                  controller: _dosageController,
                  hint: 'Ej: 1 tableta',
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 20),
                AccessibleTextField(
                  label: 'Notas (opcional)',
                  controller: _notesController,
                  hint: 'Ej: Tomar con alimentos',
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 24),
                if (_loadingOccupancy)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                  )
                else
                  CompartmentPicker(
                    selectedLetter: _compartmentLetter,
                    occupiedBy: _occupied,
                    onSelected: _onCompartmentSelected,
                  ),
                if (_compartmentError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _compartmentError!,
                    style: const TextStyle(
                      color: AppTheme.error,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _saving || _loadingOccupancy ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar medicamento'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
