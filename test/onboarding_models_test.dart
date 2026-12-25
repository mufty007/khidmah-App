import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/data/models/onboarding_models.dart';

void main() {
  const org = OrgRef(id: 'org-1', name: 'Masjid');
  const waiver = WaiverItem(
    id: 'w1',
    organizationId: 'org-1',
    title: 'Liability',
    body: 'Terms',
    version: 2,
    requiresGuardian: false,
    appliesTo: 'all',
  );

  test('unsigned when signature is for an older waiver version', () {
    final snap = OnboardingSnapshot(
      volunteerProfileId: 'vp',
      fullName: 'Amina',
      organizations: const [org],
      requirements: const [],
      progress: const [],
      waivers: const [waiver],
      signatures: [
        WaiverSignature(
          waiverId: 'w1',
          waiverVersion: 1,
          signedAt: DateTime(2026, 1, 1),
          signedName: 'Amina',
        ),
      ],
      modules: const [],
      credentials: const [],
      profileLooksComplete: true,
    );
    expect(snap.waiverIsSigned(waiver), isFalse);
    expect(snap.pendingActionCount, 1);
  });

  test('signed current version counts as complete', () {
    final snap = OnboardingSnapshot(
      volunteerProfileId: 'vp',
      fullName: 'Amina',
      organizations: const [org],
      requirements: const [
        OnboardingRequirement(
          id: 'r1',
          organizationId: 'org-1',
          label: 'Sign waiver',
          requirementType: 'waiver',
          isRequired: true,
          blocksSignup: true,
          sortOrder: 0,
          referenceId: 'w1',
        ),
      ],
      progress: const [],
      waivers: const [waiver],
      signatures: [
        WaiverSignature(
          waiverId: 'w1',
          waiverVersion: 2,
          signedAt: DateTime(2026, 6, 1),
          signedName: 'Amina',
        ),
      ],
      modules: const [],
      credentials: const [],
      profileLooksComplete: true,
    );
    expect(snap.waiverIsSigned(waiver), isTrue);
    expect(snap.requirementIsDone(snap.requirements.first), isTrue);
    expect(snap.blockingForOrg('org-1'), isEmpty);
    expect(snap.pendingActionCount, 0);
  });

  test('expired training still needs action', () {
    final module = TrainingModule(
      id: 'm1',
      organizationId: 'org-1',
      name: 'Kitchen safety',
      completionId: 'c1',
      completionStatus: 'completed',
      completedAt: DateTime(2025, 1, 1),
      expiresAt: DateTime(2025, 2, 1),
    );
    expect(module.status, TrainingStatus.expired);
    expect(module.needsAction, isTrue);
  });

  test('assigned training stays open until the volunteer submits', () {
    const module = TrainingModule(
      id: 'm2',
      organizationId: 'org-1',
      name: 'Orientation',
      completionId: 'c2',
      completionStatus: 'pending',
    );
    expect(module.status, TrainingStatus.inProgress);
    expect(module.needsAction, isTrue);
  });

  test('passed training waits for staff verification', () {
    final module = TrainingModule(
      id: 'm3',
      organizationId: 'org-1',
      name: 'Kitchen safety',
      completionId: 'c3',
      completionStatus: 'pending',
      completedAt: DateTime(2026, 12, 20),
      quizScore: 100,
    );
    expect(module.status, TrainingStatus.pending);
    expect(module.needsAction, isFalse);
  });

  test('verified training is complete', () {
    final module = TrainingModule(
      id: 'm4',
      organizationId: 'org-1',
      name: 'Kitchen safety',
      completionId: 'c4',
      completionStatus: 'verified',
      completedAt: DateTime(2026, 12, 20),
    );
    expect(module.status, TrainingStatus.completed);
    expect(module.needsAction, isFalse);
  });

  test('guardian waiver stays unsigned until the parent authorizes it', () {
    final guardianWaiver = WaiverItem(
      id: 'w2',
      organizationId: 'org-1',
      title: 'Youth consent',
      body: 'Parent consent',
      version: 1,
      requiresGuardian: true,
      appliesTo: 'all',
    );
    final snap = OnboardingSnapshot(
      volunteerProfileId: 'vp',
      fullName: 'Amina',
      organizations: const [org],
      requirements: const [],
      progress: const [],
      waivers: [guardianWaiver],
      signatures: const [],
      modules: const [],
      credentials: const [],
      profileLooksComplete: true,
      guardianRequests: [
        GuardianWaiverRequest(
          waiverId: 'w2',
          waiverVersion: 1,
          studentName: 'Amina',
          guardianEmail: 'parent@example.com',
          status: 'pending',
          expiresAt: DateTime.now().add(const Duration(days: 7)),
        ),
      ],
    );
    expect(snap.waiverIsSigned(guardianWaiver), isFalse);
    expect(snap.pendingGuardianRequest(guardianWaiver), isNotNull);
    expect(snap.pendingActionCount, 0);
  });

  test('a submitted onboarding step stops asking the volunteer', () {
    final snap = OnboardingSnapshot(
      volunteerProfileId: 'vp',
      fullName: 'Amina',
      organizations: const [org],
      requirements: const [
        OnboardingRequirement(
          id: 'r2',
          organizationId: 'org-1',
          label: 'Orientation',
          requirementType: 'orientation',
          isRequired: true,
          blocksSignup: false,
          sortOrder: 1,
        ),
      ],
      progress: const [
        OnboardingProgress(requirementId: 'r2', status: 'submitted'),
      ],
      waivers: const [],
      signatures: const [],
      modules: const [],
      credentials: const [],
      profileLooksComplete: true,
    );
    expect(snap.requirementSubmitted(snap.requirements.first), isTrue);
    expect(snap.requirementNeedsVolunteer(snap.requirements.first), isFalse);
    expect(snap.requirementIsDone(snap.requirements.first), isFalse);
    expect(snap.pendingActionCount, 0);
  });
}
