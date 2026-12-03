enum MeetupType {
  social('SOCIAL', 'Social Meetup', 'For pets to socialize, play, and get familiar.'),
  compatibility(
    'COMPATIBILITY',
    'Compatibility Meetup',
    'Observe how your pets interact and bond together.',
  ),
  breeding(
    'BREEDING',
    'Breeding Meetup',
    'Arrange a responsible breeding introduction.',
  );

  final String apiValue;
  final String title;
  final String description;

  const MeetupType(this.apiValue, this.title, this.description);

  static MeetupType fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'COMPATIBILITY':
        return MeetupType.compatibility;
      case 'BREEDING':
        return MeetupType.breeding;
      case 'SOCIAL':
      default:
        return MeetupType.social;
    }
  }
}

enum MeetupStatus {
  pending('PENDING', 'Pending'),
  confirmed('CONFIRMED', 'Confirmed'),
  rescheduleRequested('RESCHEDULE_REQUESTED', 'Reschedule Requested'),
  declined('DECLINED', 'Declined'),
  cancelled('CANCELLED', 'Cancelled'),
  completed('COMPLETED', 'Completed'),
  noShow('NO_SHOW', 'No Show');

  final String apiValue;
  final String label;

  const MeetupStatus(this.apiValue, this.label);

  static MeetupStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'CONFIRMED':
        return MeetupStatus.confirmed;
      case 'RESCHEDULE_REQUESTED':
        return MeetupStatus.rescheduleRequested;
      case 'DECLINED':
        return MeetupStatus.declined;
      case 'CANCELLED':
        return MeetupStatus.cancelled;
      case 'COMPLETED':
        return MeetupStatus.completed;
      case 'NO_SHOW':
        return MeetupStatus.noShow;
      case 'PENDING':
      default:
        return MeetupStatus.pending;
    }
  }
}

enum MeetupResponseStatus {
  pending('PENDING'),
  accepted('ACCEPTED'),
  declined('DECLINED'),
  rescheduleRequested('RESCHEDULE_REQUESTED');

  final String apiValue;
  const MeetupResponseStatus(this.apiValue);

  static MeetupResponseStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'ACCEPTED':
        return MeetupResponseStatus.accepted;
      case 'DECLINED':
        return MeetupResponseStatus.declined;
      case 'RESCHEDULE_REQUESTED':
        return MeetupResponseStatus.rescheduleRequested;
      case 'PENDING':
      default:
        return MeetupResponseStatus.pending;
    }
  }
}

enum MeetupAttendanceStatus {
  pending('PENDING'),
  attended('ATTENDED'),
  noShow('NO_SHOW');

  final String apiValue;
  const MeetupAttendanceStatus(this.apiValue);

  static MeetupAttendanceStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'ATTENDED':
        return MeetupAttendanceStatus.attended;
      case 'NO_SHOW':
        return MeetupAttendanceStatus.noShow;
      case 'PENDING':
      default:
        return MeetupAttendanceStatus.pending;
    }
  }
}

class MeetupPetSummary {
  final String id;
  final String name;
  final String? animalType;
  final String? breed;
  final String? gender;
  final String? imageUrl;

  const MeetupPetSummary({
    required this.id,
    required this.name,
    this.animalType,
    this.breed,
    this.gender,
    this.imageUrl,
  });

  factory MeetupPetSummary.fromJson(Map<String, dynamic> json) {
    return MeetupPetSummary(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Pet',
      animalType: json['animalType'] as String?,
      breed: json['breed'] as String?,
      gender: json['gender'] as String?,
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

class MeetupParticipantModel {
  final String id;
  final String userId;
  final String petId;
  final String role;
  final MeetupResponseStatus responseStatus;
  final DateTime? respondedAt;
  final MeetupAttendanceStatus attendanceStatus;
  final DateTime? attendanceReportedAt;
  final String ownerName;
  final String? ownerAvatarUrl;
  final String? ownerCity;
  final MeetupPetSummary pet;

  const MeetupParticipantModel({
    required this.id,
    required this.userId,
    required this.petId,
    required this.role,
    required this.responseStatus,
    this.respondedAt,
    required this.attendanceStatus,
    this.attendanceReportedAt,
    required this.ownerName,
    this.ownerAvatarUrl,
    this.ownerCity,
    required this.pet,
  });

  factory MeetupParticipantModel.fromJson(Map<String, dynamic> json) {
    return MeetupParticipantModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      petId: json['petId'] as String? ?? '',
      role: json['role'] as String? ?? 'RECIPIENT',
      responseStatus: MeetupResponseStatus.fromApi(
        json['responseStatus'] as String?,
      ),
      respondedAt: json['respondedAt'] != null
          ? DateTime.tryParse(json['respondedAt'].toString())?.toLocal()
          : null,
      attendanceStatus: MeetupAttendanceStatus.fromApi(
        json['attendanceStatus'] as String?,
      ),
      attendanceReportedAt: json['attendanceReportedAt'] != null
          ? DateTime.tryParse(json['attendanceReportedAt'].toString())?.toLocal()
          : null,
      ownerName: json['ownerName'] as String? ?? 'Pet Owner',
      ownerAvatarUrl: json['ownerAvatarUrl'] as String?,
      ownerCity: json['ownerCity'] as String?,
      pet: MeetupPetSummary.fromJson(
        json['pet'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class MeetupRescheduleProposalModel {
  final String id;
  final String meetupId;
  final String proposedById;
  final String proposedByName;
  final DateTime proposedScheduledAt;
  final String proposedLocation;
  final String? proposedLocationDetails;
  final String? reason;
  final MeetupResponseStatus status;
  final String? respondedById;
  final DateTime? respondedAt;
  final DateTime createdAt;

  const MeetupRescheduleProposalModel({
    required this.id,
    required this.meetupId,
    required this.proposedById,
    required this.proposedByName,
    required this.proposedScheduledAt,
    required this.proposedLocation,
    this.proposedLocationDetails,
    this.reason,
    required this.status,
    this.respondedById,
    this.respondedAt,
    required this.createdAt,
  });

  factory MeetupRescheduleProposalModel.fromJson(Map<String, dynamic> json) {
    return MeetupRescheduleProposalModel(
      id: json['id'] as String? ?? '',
      meetupId: json['meetupId'] as String? ?? '',
      proposedById: json['proposedById'] as String? ?? '',
      proposedByName: json['proposedByName'] as String? ?? 'Pet Owner',
      proposedScheduledAt:
          DateTime.tryParse(
            json['proposedScheduledAt']?.toString() ?? '',
          )?.toLocal() ??
          DateTime.now(),
      proposedLocation: json['proposedLocation'] as String? ?? '',
      proposedLocationDetails: json['proposedLocationDetails'] as String?,
      reason: json['reason'] as String?,
      status: MeetupResponseStatus.fromApi(json['status'] as String?),
      respondedById: json['respondedById'] as String?,
      respondedAt: json['respondedAt'] != null
          ? DateTime.tryParse(json['respondedAt'].toString())?.toLocal()
          : null,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class MeetupModel {
  final String id;
  final String matchId;
  final String proposerId;
  final MeetupType type;
  final MeetupStatus status;
  final DateTime scheduledAt;
  final String location;
  final String? locationDetails;
  final String? notes;
  final String? activeProposalId;
  final String? cancelledBy;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final MeetupParticipantModel? myParticipant;
  final MeetupParticipantModel? otherParticipant;
  final List<MeetupRescheduleProposalModel> proposals;

  const MeetupModel({
    required this.id,
    required this.matchId,
    required this.proposerId,
    required this.type,
    required this.status,
    required this.scheduledAt,
    required this.location,
    this.locationDetails,
    this.notes,
    this.activeProposalId,
    this.cancelledBy,
    this.cancelledAt,
    this.cancelReason,
    required this.createdAt,
    required this.updatedAt,
    this.myParticipant,
    this.otherParticipant,
    this.proposals = const [],
  });

  MeetupRescheduleProposalModel? get activeProposal {
    if (activeProposalId == null) return null;
    for (final p in proposals) {
      if (p.id == activeProposalId) return p;
    }
    return null;
  }

  /// True when the current user must respond to an incoming invitation
  /// or an incoming reschedule proposal.
  bool get needsMyResponse {
    if (status == MeetupStatus.pending) {
      return myParticipant?.responseStatus == MeetupResponseStatus.pending;
    }
    if (status == MeetupStatus.rescheduleRequested) {
      final proposal = activeProposal;
      if (proposal == null || myParticipant == null) return false;
      return proposal.proposedById != myParticipant!.userId &&
          proposal.status == MeetupResponseStatus.pending;
    }
    return false;
  }

  bool get isUpcoming => status == MeetupStatus.confirmed;

  bool get isInRequests =>
      status == MeetupStatus.pending ||
      status == MeetupStatus.rescheduleRequested;

  bool get isCompleted => status == MeetupStatus.completed;

  bool get isHistory =>
      status == MeetupStatus.declined ||
      status == MeetupStatus.cancelled ||
      status == MeetupStatus.noShow;

  bool get isPastScheduledTime => scheduledAt.isBefore(DateTime.now());

  bool get canReportAttendance =>
      status == MeetupStatus.confirmed &&
      isPastScheduledTime &&
      myParticipant?.attendanceStatus == MeetupAttendanceStatus.pending;

  bool get canCancel =>
      status == MeetupStatus.pending ||
      status == MeetupStatus.confirmed ||
      status == MeetupStatus.rescheduleRequested;

  bool get canReschedule =>
      status == MeetupStatus.pending ||
      status == MeetupStatus.confirmed ||
      status == MeetupStatus.rescheduleRequested;

  factory MeetupModel.fromJson(Map<String, dynamic> json) {
    final rawProposals = json['proposals'] as List<dynamic>? ?? const [];
    return MeetupModel(
      id: json['id'] as String? ?? '',
      matchId: json['matchId'] as String? ?? '',
      proposerId: json['proposerId'] as String? ?? '',
      type: MeetupType.fromApi(json['type'] as String?),
      status: MeetupStatus.fromApi(json['status'] as String?),
      scheduledAt:
          DateTime.tryParse(json['scheduledAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      location: json['location'] as String? ?? '',
      locationDetails: json['locationDetails'] as String?,
      notes: json['notes'] as String?,
      activeProposalId: json['activeProposalId'] as String?,
      cancelledBy: json['cancelledBy'] as String?,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())?.toLocal()
          : null,
      cancelReason: json['cancelReason'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      myParticipant: json['myParticipant'] is Map<String, dynamic>
          ? MeetupParticipantModel.fromJson(
              json['myParticipant'] as Map<String, dynamic>,
            )
          : null,
      otherParticipant: json['otherParticipant'] is Map<String, dynamic>
          ? MeetupParticipantModel.fromJson(
              json['otherParticipant'] as Map<String, dynamic>,
            )
          : null,
      proposals: rawProposals
          .whereType<Map<String, dynamic>>()
          .map(MeetupRescheduleProposalModel.fromJson)
          .toList(),
    );
  }
}
