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

  test('unknown completion status still lets the volunteer finish', () {
    const module = TrainingModule(
      id: 'm2',
      organizationId: 'org-1',
      name: 'Orientation',
      completionId: 'c2',
      completionStatus: 'assigned',
    );
    expect(module.status, TrainingStatus.notStarted);
    expect(module.needsAction, isTrue);
  });
}
