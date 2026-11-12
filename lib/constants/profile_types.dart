//* Etiquetas y textos para selección de tipo de perfil en registro v2.
import '../models/enums/profile_type.dart';

class ProfileTypes {
  ProfileTypes._();

  static const List<ProfileType> registrationOptions = [
    ProfileType.elder,
    ProfileType.caregiver,
  ];

  static String registrationDescription(ProfileType type) {
    switch (type) {
      case ProfileType.elder:
        return 'Administre sus medicamentos y alarmas de recordatorio.';
      case ProfileType.caregiver:
        return 'Supervise los medicamentos de un adulto mayor vinculado.';
    }
  }
}
