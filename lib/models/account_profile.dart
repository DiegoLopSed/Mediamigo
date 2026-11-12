//* Vista combinada paciente + cuenta familiar para el panel de perfil.
import 'family_member.dart';
import 'patient.dart';

class AccountProfile {
  const AccountProfile({
    required this.patient,
    required this.familyMember,
  });

  final Patient patient;
  final FamilyMember familyMember;
}
