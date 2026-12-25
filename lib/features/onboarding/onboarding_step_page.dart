import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/data/models/training_content.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// One onboarding step: finish the work, then submit it to staff.
class OnboardingStepPage extends ConsumerStatefulWidget {
  const OnboardingStepPage({super.key, required this.requirementId});

  final String requirementId;

  @override
  ConsumerState<OnboardingStepPage> createState() => _OnboardingStepPageState();
}

class _OnboardingStepPageState extends ConsumerState<OnboardingStepPage> {
  final _answers = <String, String>{};
  final _controllers = <String, TextEditingController>{};
  final _openedVideos = <String>{};
  final _watchedVideos = <String>{};
  bool _confirmed = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String id) {
    return _controllers.putIfAbsent(id, TextEditingController.new);
  }

  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        nfToast(context, 'Couldn’t open that video.', error: true);
      }
      return;
    }
    if (mounted) setState(() => _openedVideos.add(url));
  }

  Future<void> _submit(OnboardingRequirement requirement) async {
    if (_saving) return;
    final videos = extractTrainingVideos([requirement.description]);
    if (videos.any((url) => !_watchedVideos.contains(url))) {
      nfToast(context, 'Watch each video, then confirm you finished it.', error: true);
      return;
    }
    if (requirement.requirementType == 'questionnaire') {
      for (final field in requirement.fields) {
        final value = field.type == 'text' || field.type == 'textarea'
            ? _controller(field.id).text
            : (_answers[field.id] ?? '');
        if (field.required && value.trim().isEmpty) {
          nfToast(context, 'Answer “${field.label}”.', error: true);
          return;
        }
        _answers[field.id] = value.trim();
      }
    } else if (!_confirmed) {
      nfToast(context, 'Confirm that you finished this step.', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(onboardingRepositoryProvider).submitOnboardingStep(
        requirement: requirement,
        notes: requirement.requirementType == 'questionnaire'
            ? jsonEncode(_answers)
            : 'Volunteer submitted this step.',
      );
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      nfToast(context, 'Submitted. Your admin and coordinators have been notified.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile/onboarding');
      }
    } catch (e) {
      if (mounted) {
        nfToast(context, 'Couldn’t submit that. $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(onboardingSnapshotProvider);
    return snap.when(
      loading: () => const Scaffold(
        backgroundColor: KhidmahColors.page,
        body: NfLoading(),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: KhidmahColors.page,
        body: Center(
          child: NfError(
            onRetry: () => ref.invalidate(onboardingSnapshotProvider),
          ),
        ),
      ),
      data: (data) {
        OnboardingRequirement? requirement;
        for (final r in data.requirements) {
          if (r.id == widget.requirementId) requirement = r;
        }
        if (requirement == null) {
          return NfPage(
            backLabel: 'Onboarding',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go('/profile/onboarding'),
            title: 'Onboarding',
            children: const [
              SizedBox(height: 24),
              NfEmpty(
                icon: Icons.checklist_outlined,
                title: 'This step isn’t available',
                message: 'It may have been turned off or assigned to someone else.',
              ),
            ],
          );
        }

        final done = data.requirementIsDone(requirement);
        final submitted = data.requirementSubmitted(requirement);
        final progress = data.progressFor(requirement.id);
        final videos = extractTrainingVideos([requirement.description]);
        final desc = requirement.description ?? '';
        final canAct = !done && !submitted;

        return NfPage(
          backLabel: 'Onboarding',
          onBack: () => context.canPop()
              ? context.pop()
              : context.go('/profile/onboarding'),
          title: requirement.label,
          subtitle: data.orgName(requirement.organizationId),
          children: [
            const SizedBox(height: 16),
            NfCard(
              child: Row(
                children: [
                  NfIconTile(
                    icon: done
                        ? Icons.check_rounded
                        : submitted
                        ? Icons.hourglass_top_rounded
                        : Icons.checklist_outlined,
                    tone: done
                        ? KhidmahTone.green
                        : submitted
                        ? KhidmahTone.blue
                        : KhidmahTone.amber,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          done
                              ? 'Complete'
                              : submitted
                              ? 'Submitted'
                              : 'Action needed',
                          style: NfType.title(size: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          done
                              ? 'This step is complete. Your admin and coordinators were notified.'
                              : submitted
                              ? 'An admin or coordinator will review what you sent.'
                              : 'Finish this step, then submit it.',
                          style: NfType.meta(size: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (desc.isNotEmpty) ...[
              const NfSectionHeader(title: 'What to do'),
              NfCard(
                child: desc.contains('<')
                    ? KhidmahHtml(desc, textStyle: NfType.body(size: 14.5))
                    : Text(desc, style: NfType.body(size: 14.5)),
              ),
            ],
            if (videos.isNotEmpty) ...[
              const NfSectionHeader(title: 'Video'),
              for (final url in videos) ...[
                NfCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(url, style: NfType.meta(size: 12.5)),
                      const SizedBox(height: 12),
                      NfButton(
                        label: _openedVideos.contains(url)
                            ? 'Watch again'
                            : 'Watch video',
                        icon: Icons.play_arrow_rounded,
                        style: NfButtonStyle.night,
                        onPressed: () => _openVideo(url),
                      ),
                      if (canAct)
                        CheckboxListTile(
                          value: _watchedVideos.contains(url),
                          onChanged: _openedVideos.contains(url)
                              ? (v) => setState(() {
                                  if (v ?? false) {
                                    _watchedVideos.add(url);
                                  } else {
                                    _watchedVideos.remove(url);
                                  }
                                })
                              : null,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: KhidmahColors.night,
                          title: Text(
                            _openedVideos.contains(url)
                                ? 'I watched this video.'
                                : 'Open the video first, then confirm you watched it.',
                            style: NfType.body(size: 13.5),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
            if (requirement.requirementType == 'waiver') ...[
              const SizedBox(height: 8),
              NfButton(
                label: 'Review and sign waiver',
                onPressed: () {
                  final waiver = _waiverFor(data, requirement!);
                  if (waiver == null) {
                    nfToast(context, 'No waiver is attached to this step.', error: true);
                    return;
                  }
                  context.push('/profile/onboarding/waiver/${waiver.id}');
                },
              ),
            ],
            if (requirement.requirementType == 'training') ...[
              const SizedBox(height: 8),
              NfButton(
                label: 'Open training',
                onPressed: () {
                  if (requirement!.referenceId != null) {
                    context.push('/profile/training/${requirement.referenceId}');
                  } else {
                    context.push('/profile/training');
                  }
                },
              ),
            ],
            if (requirement.requirementType == 'profile') ...[
              const SizedBox(height: 8),
              NfButton(
                label: 'Edit profile',
                style: NfButtonStyle.outline,
                onPressed: () => context.push('/profile/edit'),
              ),
            ],
            if (requirement.requirementType == 'questionnaire' && canAct) ...[
              const NfSectionHeader(title: 'Questions'),
              for (final field in requirement.fields) ...[
                _QuestionField(
                  field: field,
                  controller: field.type == 'text' || field.type == 'textarea'
                      ? _controller(field.id)
                      : null,
                  value: _answers[field.id],
                  onChanged: (v) => setState(() => _answers[field.id] = v),
                ),
                const SizedBox(height: 12),
              ],
            ],
            if (progress?.notes != null &&
                progress!.notes!.isNotEmpty &&
                (done || submitted)) ...[
              const SizedBox(height: 8),
              NfCard(
                child: Text(
                  progress.completedAt == null
                      ? 'Your submission is on file.'
                      : 'Submitted ${DateFormat('MMM d, yyyy').format(progress.completedAt!.toLocal())}.',
                  style: NfType.meta(size: 13.5),
                ),
              ),
            ],
            if (canAct &&
                requirement.requirementType != 'waiver' &&
                requirement.requirementType != 'training') ...[
              if (requirement.requirementType != 'questionnaire') ...[
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _confirmed,
                  onChanged: (v) => setState(() => _confirmed = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: KhidmahColors.night,
                  title: Text(
                    requirement.requirementType == 'profile'
                        ? 'My profile is up to date and ready to submit.'
                        : 'I finished this step and I’m ready to submit it.',
                    style: NfType.body(size: 13.5),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              NfButton(
                label: 'Mark done and submit',
                loading: _saving,
                onPressed: () => _submit(requirement!),
              ),
              const SizedBox(height: 8),
              Text(
                'Submitting marks this done and notifies your admin and coordinators.',
                style: NfType.meta(size: 13),
              ),
            ],
          ],
        );
      },
    );
  }

  WaiverItem? _waiverFor(OnboardingSnapshot data, OnboardingRequirement requirement) {
    if (requirement.referenceId != null) {
      for (final w in data.waivers) {
        if (w.id == requirement.referenceId) return w;
      }
    }
    for (final w in data.waivers) {
      if (w.organizationId == requirement.organizationId) return w;
    }
    return null;
  }
}

class _QuestionField extends StatelessWidget {
  const _QuestionField({
    required this.field,
    required this.onChanged,
    this.controller,
    this.value,
  });

  final OnboardingField field;
  final TextEditingController? controller;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.required ? field.label : '${field.label} (optional)',
            style: NfType.title(size: 15),
          ),
          const SizedBox(height: 10),
          if (field.type == 'textarea' || field.type == 'text')
            TextField(
              controller: controller,
              minLines: field.type == 'textarea' ? 3 : 1,
              maxLines: field.type == 'textarea' ? 6 : 1,
              onChanged: onChanged,
              decoration: _deco('Your answer'),
            )
          else if (field.type == 'yesno')
            RadioGroup<String>(
              groupValue: value,
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
              child: Column(
                children: [
                  for (final option in const ['Yes', 'No'])
                    RadioListTile<String>(
                      value: option,
                      contentPadding: EdgeInsets.zero,
                      activeColor: KhidmahColors.night,
                      title: Text(option, style: NfType.body(size: 14)),
                    ),
                ],
              ),
            )
          else
            RadioGroup<String>(
              groupValue: value,
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
              child: Column(
                children: [
                  for (final option in field.options)
                    RadioListTile<String>(
                      value: option,
                      contentPadding: EdgeInsets.zero,
                      activeColor: KhidmahColors.night,
                      title: Text(option, style: NfType.body(size: 14)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: KhidmahColors.night, width: 1.4),
    ),
  );
}
