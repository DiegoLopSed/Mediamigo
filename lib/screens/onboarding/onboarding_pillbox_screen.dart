//* Tras crear la cuenta: vinculación del pastillero (pantalla inmediata).
import 'package:flutter/material.dart';

import '../device/pillbox_pairing_wizard_screen.dart';
import '../tutorial/tutorial_screen.dart';

/// Flujo post-registro: el asistente Wi‑Fi es la siguiente pantalla.
class OnboardingPillboxScreen extends StatelessWidget {
  const OnboardingPillboxScreen({super.key});

  void _goTutorial(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const TutorialScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PillboxPairingWizardScreen(
      allowSkip: true,
      skipLabel: 'Intentarlo más tarde',
      onCompleted: () => _goTutorial(context),
      onSkipped: () => _goTutorial(context),
    );
  }
}
