/// Volunteer-facing onboarding, waiver, training and credential records.
library;

class OrgRef {
  const OrgRef({required this.id, required this.name});
  final String id;
  final String name;
}

class OnboardingRequirement {
  const OnboardingRequirement({
    required this.id,
    required this.organizationId,
    required this.label,
    required this.requirementType,
    required this.isRequired,
    required this.blocksSignup,
    required this.sortOrder,
    this.description,
    this.referenceId,
  });

  final String id;
  final String organizationId;
  final String label;
  final String? description;
  final String requirementType;
  final String? referenceId;
  final bool isRequired;
  final bool blocksSignup;
  final int sortOrder;

  factory OnboardingRequirement.fromMap(Map<String, dynamic> m) =>
      OnboardingRequirement(
        id: m['id'] as String,
        organizationId: m['organization_id'] as String,
        label: (m['label'] as String?)?.trim().isNotEmpty == true
            ? (m['label'] as String).trim()
            : 'Onboarding step',
        description: (m['description'] as String?)?.trim(),
        requirementType: (m['requirement_type'] as String?) ?? 'other',
        referenceId: m['reference_id'] as String?,
        isRequired: m['is_required'] as bool? ?? true,
        blocksSignup: m['blocks_signup'] as bool? ?? false,
        sortOrder: (m['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class OnboardingProgress {
  const OnboardingProgress({
    required this.requirementId,
    required this.status,
    this.completedAt,
  });

  final String requirementId;
  final String status;
  final DateTime? completedAt;

  bool get isDone => status == 'complete' || status == 'waived';

  factory OnboardingProgress.fromMap(Map<String, dynamic> m) =>
      OnboardingProgress(
        requirementId: m['requirement_id'] as String,
        status: (m['status'] as String?) ?? 'pending',
        completedAt: _parseTime(m['completed_at']),
      );
}

class WaiverItem {
  const WaiverItem({
    required this.id,
    required this.organizationId,
    required this.title,
    required this.body,
    required this.version,
    required this.requiresGuardian,
    required this.appliesTo,
    this.expiryMonths,
    this.departmentId,
    this.opportunityId,
  });

  final String id;
  final String organizationId;
  final String title;
  final String body;
  final int version;
  final bool requiresGuardian;
  final int? expiryMonths;
  final String appliesTo;
  final String? departmentId;
  final String? opportunityId;

  factory WaiverItem.fromMap(Map<String, dynamic> m) => WaiverItem(
    id: m['id'] as String,
    organizationId: m['organization_id'] as String,
    title: (m['title'] as String?)?.trim().isNotEmpty == true
        ? (m['title'] as String).trim()
        : 'Waiver',
    body: (m['body'] as String?) ?? '',
    version: (m['version'] as num?)?.toInt() ?? 1,
    requiresGuardian: m['requires_guardian'] as bool? ?? false,
    expiryMonths: (m['expiry_months'] as num?)?.toInt(),
    appliesTo: (m['applies_to'] as String?) ?? 'all',
    departmentId: m['department_id'] as String?,
    opportunityId: m['opportunity_id'] as String?,
  );
}

class WaiverSignature {
  const WaiverSignature({
    required this.waiverId,
    required this.waiverVersion,
    required this.signedAt,
    required this.signedName,
    this.expiresAt,
    this.guardianName,
  });

  final String waiverId;
  final int waiverVersion;
  final DateTime signedAt;
  final String signedName;
  final DateTime? expiresAt;
  final String? guardianName;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  factory WaiverSignature.fromMap(Map<String, dynamic> m) => WaiverSignature(
    waiverId: m['waiver_id'] as String,
    waiverVersion: (m['waiver_version'] as num?)?.toInt() ?? 1,
    signedAt: _parseTime(m['signed_at']) ?? DateTime.now(),
    signedName: (m['signed_name'] as String?) ?? '',
    expiresAt: _parseTime(m['expires_at']),
    guardianName: m['guardian_name'] as String?,
  );
}

enum TrainingStatus { notStarted, pending, completed, expired }

class TrainingModule {
  const TrainingModule({
    required this.id,
    required this.organizationId,
    required this.name,
    this.description,
    this.requiredForSkills = const [],
    this.expiresAfterDays,
    this.completionId,
    this.completionStatus,
    this.completedAt,
    this.expiresAt,
    this.verifiedBy,
    this.resourceUrl,
  });

  final String id;
  final String organizationId;
  final String name;
  final String? description;
  final List<String> requiredForSkills;
  final int? expiresAfterDays;
  final String? completionId;
  final String? completionStatus;
  final DateTime? completedAt;
  final DateTime? expiresAt;
  final String? verifiedBy;
  final String? resourceUrl;

  TrainingStatus get status {
    if (completionId == null) return TrainingStatus.notStarted;
    if (completionStatus == 'expired' ||
        (expiresAt != null && expiresAt!.isBefore(DateTime.now()))) {
      return TrainingStatus.expired;
    }
    if (completionStatus == 'pending') return TrainingStatus.pending;
    if (completionStatus == 'completed') return TrainingStatus.completed;
    // A leftover row with an unknown status still needs the volunteer to act.
    return TrainingStatus.notStarted;
  }

  bool get needsAction =>
      status == TrainingStatus.notStarted || status == TrainingStatus.expired;

  String get statusLabel => switch (status) {
    TrainingStatus.notStarted => 'Not started',
    TrainingStatus.pending => 'Awaiting verification',
    TrainingStatus.completed => 'Verified',
    TrainingStatus.expired => 'Expired',
  };

  factory TrainingModule.fromMaps({
    required Map<String, dynamic> module,
    Map<String, dynamic>? completion,
  }) {
    final skills = module['required_for_skills'];
    return TrainingModule(
      id: module['id'] as String,
      organizationId: module['organization_id'] as String,
      name: (module['name'] as String?)?.trim().isNotEmpty == true
          ? (module['name'] as String).trim()
          : 'Training',
      description: _firstText(module, const [
        'description',
        'content',
        'body',
        'instructions',
      ]),
      requiredForSkills: skills is List
          ? skills.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : const [],
      expiresAfterDays: (module['expires_after_days'] as num?)?.toInt(),
      completionId: completion?['id'] as String?,
      completionStatus: completion?['status'] as String?,
      completedAt: _parseTime(completion?['completed_at']),
      expiresAt: _parseTime(completion?['expires_at']),
      verifiedBy: completion?['verified_by'] as String?,
      resourceUrl: _firstText(module, const [
        'resource_url',
        'content_url',
        'video_url',
        'url',
        'link',
      ]),
    );
  }
}

class CredentialItem {
  const CredentialItem({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.status,
    this.credentialType,
    this.issuer,
    this.expiresOn,
    this.notes,
  });

  final String id;
  final String organizationId;
  final String name;
  final String status;
  final String? credentialType;
  final String? issuer;
  final DateTime? expiresOn;
  final String? notes;

  bool get isExpired =>
      status == 'expired' ||
      (expiresOn != null &&
          expiresOn!.isBefore(
            DateTime.now().subtract(const Duration(days: 1)),
          ));

  factory CredentialItem.fromMap(Map<String, dynamic> m) => CredentialItem(
    id: m['id'] as String,
    organizationId: m['organization_id'] as String,
    name: (m['name'] as String?)?.trim().isNotEmpty == true
        ? (m['name'] as String).trim()
        : 'Credential',
    status: (m['status'] as String?) ?? 'pending',
    credentialType: m['credential_type'] as String?,
    issuer: m['issuer'] as String?,
    expiresOn: _parseTime(m['expires_on']),
    notes: m['notes'] as String?,
  );
}

class OnboardingSnapshot {
  const OnboardingSnapshot({
    required this.volunteerProfileId,
    required this.fullName,
    required this.organizations,
    required this.requirements,
    required this.progress,
    required this.waivers,
    required this.signatures,
    required this.modules,
    required this.credentials,
    required this.profileLooksComplete,
  });

  final String? volunteerProfileId;
  final String fullName;
  final List<OrgRef> organizations;
  final List<OnboardingRequirement> requirements;
  final List<OnboardingProgress> progress;
  final List<WaiverItem> waivers;
  final List<WaiverSignature> signatures;
  final List<TrainingModule> modules;
  final List<CredentialItem> credentials;
  final bool profileLooksComplete;

  static const empty = OnboardingSnapshot(
    volunteerProfileId: null,
    fullName: '',
    organizations: [],
    requirements: [],
    progress: [],
    waivers: [],
    signatures: [],
    modules: [],
    credentials: [],
    profileLooksComplete: false,
  );

  String orgName(String id) {
    for (final o in organizations) {
      if (o.id == id) return o.name;
    }
    return 'Organization';
  }

  OnboardingProgress? progressFor(String requirementId) {
    for (final p in progress) {
      if (p.requirementId == requirementId) return p;
    }
    return null;
  }

  WaiverSignature? signatureFor(WaiverItem waiver) {
    WaiverSignature? best;
    for (final s in signatures) {
      if (s.waiverId == waiver.id && s.waiverVersion == waiver.version) {
        if (best == null || s.signedAt.isAfter(best.signedAt)) best = s;
      }
    }
    return best;
  }

  bool waiverIsSigned(WaiverItem waiver) {
    final s = signatureFor(waiver);
    return s != null && !s.isExpired;
  }

  List<WaiverItem> get unsignedWaivers =>
      waivers.where((w) => !waiverIsSigned(w)).toList();

  List<TrainingModule> get actionableModules =>
      modules.where((m) => m.needsAction).toList();

  bool requirementIsDone(OnboardingRequirement r) {
    if (progressFor(r.id)?.isDone == true) return true;
    switch (r.requirementType) {
      case 'waiver':
        if (r.referenceId != null) {
          for (final w in waivers) {
            if (w.id == r.referenceId) return waiverIsSigned(w);
          }
        }
        final orgWaivers = waivers
            .where((w) => w.organizationId == r.organizationId)
            .toList();
        return orgWaivers.isNotEmpty && orgWaivers.every(waiverIsSigned);
      case 'training':
        if (r.referenceId != null) {
          for (final m in modules) {
            if (m.id == r.referenceId) {
              return m.status == TrainingStatus.completed ||
                  m.status == TrainingStatus.pending;
            }
          }
        }
        final orgModules = modules
            .where((m) => m.organizationId == r.organizationId)
            .toList();
        return orgModules.isNotEmpty &&
            orgModules.every(
              (m) =>
                  m.status == TrainingStatus.completed ||
                  m.status == TrainingStatus.pending,
            );
      case 'profile':
        return profileLooksComplete;
      default:
        return false;
    }
  }

  bool requirementNeedsVolunteer(OnboardingRequirement r) {
    if (requirementIsDone(r)) return false;
    return r.requirementType == 'waiver' ||
        r.requirementType == 'training' ||
        r.requirementType == 'profile';
  }

  int get completedRequiredCount =>
      requirements.where((r) => r.isRequired && requirementIsDone(r)).length;

  int get requiredCount => requirements.where((r) => r.isRequired).length;

  double get progressValue {
    if (requiredCount == 0) {
      final extras = waivers.length + modules.length;
      if (extras == 0) return 1;
      final done =
          waivers.where(waiverIsSigned).length +
          modules
              .where(
                (m) =>
                    m.status == TrainingStatus.completed ||
                    m.status == TrainingStatus.pending,
              )
              .length;
      return done / extras;
    }
    return completedRequiredCount / requiredCount;
  }

  /// Items the volunteer can act on right now (unsigned waivers, unfinished
  /// training, incomplete profile steps). Used for badges.
  int get pendingActionCount {
    var n = unsignedWaivers.length + actionableModules.length;
    for (final r in requirements) {
      if (r.requirementType == 'profile' && requirementNeedsVolunteer(r)) {
        n++;
      }
    }
    return n;
  }

  List<OnboardingRequirement> blockingForOrg(String? organizationId) {
    if (organizationId == null) return const [];
    return requirements
        .where(
          (r) =>
              r.organizationId == organizationId &&
              r.blocksSignup &&
              r.isRequired &&
              !requirementIsDone(r),
        )
        .toList();
  }
}

DateTime? _parseTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}

String? _firstText(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}
