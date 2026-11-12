//* Vínculo entre perfil cuidador y perfil adulto mayor (tabla `care_links` — v2).
import 'enums/care_link_status.dart';

class CareLink {
  const CareLink({
    this.id,
    required this.elderProfileId,
    required this.caregiverProfileId,
    this.status = CareLinkStatus.pending,
    required this.linkedAt,
  });

  final int? id;
  final int elderProfileId;
  final int caregiverProfileId;
  final CareLinkStatus status;
  final DateTime linkedAt;

  bool get isActive => status == CareLinkStatus.active;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'elder_profile_id': elderProfileId,
        'caregiver_profile_id': caregiverProfileId,
        'status': status.value,
        'linked_at': linkedAt.toIso8601String(),
      };

  factory CareLink.fromMap(Map<String, Object?> map) => CareLink(
        id: map['id'] as int?,
        elderProfileId: map['elder_profile_id'] as int,
        caregiverProfileId: map['caregiver_profile_id'] as int,
        status: CareLinkStatus.fromValue(map['status'] as String),
        linkedAt: DateTime.parse(map['linked_at'] as String),
      );
}
