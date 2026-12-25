import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/training_content.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// One assigned module: reading, required videos, quiz, then submit to staff.
class TrainingDetailPage extends ConsumerStatefulWidget {
  const TrainingDetailPage({super.key, required this.moduleId});

  final String moduleId;

  @override
  ConsumerState<TrainingDetailPage> createState() => _TrainingDetailPageState();
}

class _TrainingDetailPageState extends ConsumerState<TrainingDetailPage> {
  TrainingLesson? _lesson;
  bool _loading = true;
  bool _saving = false;
  bool _readConfirmed = false;
  final _openedVideos = <String>{};
  final _watchedVideos = <String>{};
  final _answers = <String, int>{};
  TrainingSubmitResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lesson = await ref
        .read(onboardingRepositoryProvider)
        .fetchLesson(widget.moduleId);
    final prefs = await SharedPreferences.getInstance();
    final watched = prefs.getStringList(_watchKey) ?? const <String>[];
    if (!mounted) return;
    setState(() {
      _lesson = lesson;
      _watchedVideos
        ..clear()
        ..addAll(watched);
      _openedVideos.addAll(watched);
      _loading = false;
    });
  }

  String get _watchKey => 'training_watched_${widget.moduleId}';

  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        nfToast(context, 'Couldn’t open that video.', error: true);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _openedVideos.add(url));
  }

  Future<void> _markWatched(String url, bool watched) async {
    setState(() {
      if (watched) {
        _watchedVideos.add(url);
      } else {
        _watchedVideos.remove(url);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_watchKey, _watchedVideos.toList());
  }

  Future<void> _submit(TrainingLesson lesson) async {
    if (_saving) return;
    if (lesson.hasReading && !_readConfirmed) {
      nfToast(context, 'Confirm that you finished the reading.', error: true);
      return;
    }
    if (lesson.hasVideo &&
        lesson.videoUrls.any((url) => !_watchedVideos.contains(url))) {
      nfToast(context, 'Watch each video, then confirm you finished it.', error: true);
      return;
    }
    if (lesson.hasQuiz &&
        lesson.quiz.any((q) => !_answers.containsKey(q.id))) {
      nfToast(context, 'Answer every quiz question.', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final result = await ref.read(onboardingRepositoryProvider).submitTraining(
        lesson: lesson,
        answers: Map<String, int>.from(_answers),
        confirmedReading: !lesson.hasReading || _readConfirmed,
        confirmedVideos: !lesson.hasVideo ||
            lesson.videoUrls.every(_watchedVideos.contains),
      );
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      setState(() => _result = result);
      if (result.passed) {
        nfToast(
          context,
          result.requiresVerification
              ? 'Submitted. An admin or coordinator will review it.'
              : 'Training complete.',
        );
        await _load();
      } else {
        nfToast(
          context,
          'Score ${result.score}%. You need ${result.passScore}% to pass.',
          error: true,
        );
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
    if (_loading) {
      return const Scaffold(
        backgroundColor: KhidmahColors.page,
        body: NfLoading(),
      );
    }
    final lesson = _lesson;
    if (lesson == null) {
      return NfPage(
        backLabel: 'Training',
        onBack: () =>
            context.canPop() ? context.pop() : context.go('/profile/training'),
        title: 'Training',
        children: const [
          SizedBox(height: 24),
          NfEmpty(
            icon: Icons.school_outlined,
            title: 'This module isn’t available',
            message: 'It may have been turned off by the organization.',
          ),
        ],
      );
    }

    final org = ref.watch(onboardingSnapshotProvider).valueOrNull?.orgName(
          lesson.organizationId,
        ) ??
        'Organization';
    final canAct = lesson.canSubmit;
    final reading = lesson.readingText;
    final looksHtml = reading.contains('<');

    return NfPage(
      backLabel: 'Training',
      onBack: () =>
          context.canPop() ? context.pop() : context.go('/profile/training'),
      title: lesson.name,
      subtitle: org,
      children: [
        const SizedBox(height: 16),
        NfCard(
          child: Row(
            children: [
              NfIconTile(
                icon: lesson.verified
                    ? Icons.check_rounded
                    : lesson.awaitingVerification
                    ? Icons.hourglass_top_rounded
                    : Icons.school_outlined,
                tone: lesson.verified
                    ? KhidmahTone.green
                    : lesson.awaitingVerification
                    ? KhidmahTone.blue
                    : KhidmahTone.amber,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_statusTitle(lesson), style: NfType.title(size: 15)),
                    const SizedBox(height: 2),
                    Text(_statusHelp(lesson), style: NfType.meta(size: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (lesson.description != null &&
            lesson.description != lesson.content) ...[
          const SizedBox(height: 12),
          Text(lesson.description!, style: NfType.meta(size: 13.5)),
        ],
        if (lesson.quizScore != null) ...[
          const SizedBox(height: 12),
          NfCard(
            child: Text(
              'Last score: ${lesson.quizScore}% · pass mark ${lesson.passScore}%',
              style: NfType.meta(size: 13.5),
            ),
          ),
        ],
        const NfSectionHeader(title: 'Steps'),
        NfListCard(
          children: [
            if (lesson.hasReading)
              NfRow(
                leading: NfIconTile(
                  icon: _readConfirmed || !canAct
                      ? Icons.check_rounded
                      : Icons.menu_book_outlined,
                  tone: _readConfirmed || !canAct
                      ? KhidmahTone.green
                      : KhidmahTone.amber,
                  size: 40,
                  radius: 12,
                ),
                title: 'Reading',
                subtitle: 'Read the lesson before you submit.',
                chevron: false,
              ),
            if (lesson.hasVideo)
              NfRow(
                leading: NfIconTile(
                  icon: lesson.videoUrls.every(_watchedVideos.contains) || !canAct
                      ? Icons.check_rounded
                      : Icons.play_circle_outline_rounded,
                  tone: lesson.videoUrls.every(_watchedVideos.contains) || !canAct
                      ? KhidmahTone.green
                      : KhidmahTone.amber,
                  size: 40,
                  radius: 12,
                ),
                title: 'Video',
                subtitle: lesson.videoUrls.length == 1
                    ? 'Watch the required video.'
                    : 'Watch all ${lesson.videoUrls.length} required videos.',
                chevron: false,
              ),
            if (lesson.hasQuiz)
              NfRow(
                leading: NfIconTile(
                  icon: lesson.quiz.every((q) => _answers.containsKey(q.id)) ||
                          !canAct
                      ? Icons.check_rounded
                      : Icons.quiz_outlined,
                  tone: lesson.quiz.every((q) => _answers.containsKey(q.id)) ||
                          !canAct
                      ? KhidmahTone.green
                      : KhidmahTone.amber,
                  size: 40,
                  radius: 12,
                ),
                title: 'Quiz',
                subtitle: 'Answer every question. Pass mark ${lesson.passScore}%.',
                chevron: false,
              ),
            NfRow(
              leading: const NfIconTile(
                icon: Icons.send_outlined,
                size: 40,
                radius: 12,
              ),
              title: 'Submit',
              subtitle: lesson.requiresVerification
                  ? 'Send it to an admin or coordinator to verify.'
                  : 'Submit when every required step is done.',
              chevron: false,
            ),
          ],
        ),
        if (lesson.hasReading) ...[
          const NfSectionHeader(title: 'Reading'),
          NfCard(
            child: looksHtml
                ? KhidmahHtml(reading, textStyle: NfType.body(size: 14.5))
                : Text(reading, style: NfType.body(size: 14.5)),
          ),
        ],
        if (lesson.hasVideo) ...[
          const NfSectionHeader(title: 'Video'),
          for (final url in lesson.videoUrls) ...[
            NfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Required video', style: NfType.title(size: 15)),
                  const SizedBox(height: 4),
                  Text(url, style: NfType.meta(size: 12.5)),
                  const SizedBox(height: 12),
                  NfButton(
                    label: _openedVideos.contains(url) ? 'Watch again' : 'Watch video',
                    icon: Icons.play_arrow_rounded,
                    style: NfButtonStyle.night,
                    onPressed: () => _openVideo(url),
                  ),
                  if (canAct) ...[
                    const SizedBox(height: 4),
                    CheckboxListTile(
                      value: _watchedVideos.contains(url),
                      onChanged: _openedVideos.contains(url)
                          ? (v) => _markWatched(url, v ?? false)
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
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (lesson.hasQuiz && canAct) ...[
          const NfSectionHeader(title: 'Quiz'),
          for (var i = 0; i < lesson.quiz.length; i++) ...[
            _QuizCard(
              index: i,
              question: lesson.quiz[i],
              selected: _answers[lesson.quiz[i].id],
              onSelect: (value) =>
                  setState(() => _answers[lesson.quiz[i].id] = value),
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (lesson.requiredForSkills.isNotEmpty) ...[
          const SizedBox(height: 4),
          NfCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Required for', style: NfType.label()),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final s in lesson.requiredForSkills)
                      Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: KhidmahColors.violetSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s,
                          style: NfType.label(color: KhidmahColors.violet),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (lesson.expiresAfterDays != null) ...[
          const SizedBox(height: 12),
          NfCard(
            child: Text(
              'This training expires ${lesson.expiresAfterDays} days after it is completed.',
              style: NfType.meta(size: 13.5),
            ),
          ),
        ],
        if (lesson.completedAt != null) ...[
          const SizedBox(height: 12),
          NfCard(
            child: Text(
              [
                'Submitted ${DateFormat('MMM d, yyyy').format(lesson.completedAt!.toLocal())}',
                if (lesson.expiresAt != null)
                  'Expires ${DateFormat('MMM d, yyyy').format(lesson.expiresAt!.toLocal())}',
              ].join(' · '),
              style: NfType.meta(size: 13.5),
            ),
          ),
        ],
        if (_result != null && !_result!.passed) ...[
          const SizedBox(height: 12),
          NfCard(
            color: KhidmahColors.roseSoft,
            shadow: false,
            child: Text(
              'You scored ${_result!.score}%. Review the lesson and try the quiz again.',
              style: NfType.body(size: 14),
            ),
          ),
        ],
        if (canAct) ...[
          if (lesson.hasReading) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _readConfirmed,
              onChanged: (v) => setState(() => _readConfirmed = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: KhidmahColors.night,
              title: Text(
                'I finished the reading.',
                style: NfType.body(size: 13.5),
              ),
            ),
          ],
          const SizedBox(height: 8),
          NfButton(
            label: lesson.expired ? 'Submit renewal' : 'Mark done and submit',
            loading: _saving,
            onPressed: () => _submit(lesson),
          ),
          const SizedBox(height: 8),
          Text(
            lesson.requiresVerification
                ? 'Submitting sends this to your admin and coordinators.'
                : 'Submitting records that you finished this module.',
            style: NfType.meta(size: 13),
          ),
        ],
      ],
    );
  }

  String _statusTitle(TrainingLesson lesson) {
    if (lesson.expired) return 'Expired';
    if (lesson.verified) return 'Verified';
    if (lesson.awaitingVerification) return 'Awaiting verification';
    return 'In progress';
  }

  String _statusHelp(TrainingLesson lesson) {
    if (lesson.expired) return 'This training expired. Finish it again.';
    if (lesson.verified) return 'This module is verified.';
    if (lesson.awaitingVerification) {
      return 'An admin or coordinator still needs to verify this.';
    }
    return 'Finish the reading, videos, and quiz, then submit.';
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({
    required this.index,
    required this.question,
    required this.selected,
    required this.onSelect,
  });

  final int index;
  final TrainingQuizQuestion question;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${index + 1}. ${question.prompt}',
            style: NfType.title(size: 15),
          ),
          const SizedBox(height: 8),
          RadioGroup<int>(
            groupValue: selected,
            onChanged: (v) {
              if (v != null) onSelect(v);
            },
            child: Column(
              children: [
                for (var i = 0; i < question.options.length; i++)
                  RadioListTile<int>(
                    value: i,
                    contentPadding: EdgeInsets.zero,
                    activeColor: KhidmahColors.night,
                    title: Text(question.options[i], style: NfType.body(size: 14)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
