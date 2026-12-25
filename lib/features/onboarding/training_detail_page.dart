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

enum _LessonTab { reading, video, quiz, submit }

/// One assigned module: reading issues, videos, quiz, then submit to staff.
class TrainingDetailPage extends ConsumerStatefulWidget {
  const TrainingDetailPage({super.key, required this.moduleId});

  final String moduleId;

  @override
  ConsumerState<TrainingDetailPage> createState() => _TrainingDetailPageState();
}

class _TrainingDetailPageState extends ConsumerState<TrainingDetailPage> {
  final _scroll = ScrollController();
  TrainingLesson? _lesson;
  bool _loading = true;
  bool _saving = false;
  bool _readConfirmed = false;
  final _openedVideos = <String>{};
  final _watchedVideos = <String>{};
  final _answers = <String, int>{};
  final _seenSections = <int>{};
  TrainingSubmitResult? _result;
  _LessonTab _tab = _LessonTab.reading;
  int _sectionIndex = 0;
  int _quizIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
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
      _tab = _firstTab(lesson);
      _sectionIndex = 0;
      _quizIndex = 0;
      _seenSections
        ..clear()
        ..add(0);
    });
  }

  _LessonTab _firstTab(TrainingLesson? lesson) {
    if (lesson == null) return _LessonTab.reading;
    if (lesson.hasReading) return _LessonTab.reading;
    if (lesson.hasVideo) return _LessonTab.video;
    if (lesson.hasQuiz && lesson.canSubmit) return _LessonTab.quiz;
    return lesson.canSubmit ? _LessonTab.submit : _LessonTab.reading;
  }

  String get _watchKey => 'training_watched_${widget.moduleId}';

  List<TrainingSection> _sections(TrainingLesson lesson) =>
      splitTrainingSections(lesson.readingText);

  bool _readAllSections(TrainingLesson lesson) {
    final sections = _sections(lesson);
    if (sections.length <= 1) return true;
    return _seenSections.length >= sections.length;
  }

  void _selectTab(_LessonTab tab) {
    setState(() => _tab = tab);
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  void _selectSection(int index, int total) {
    setState(() {
      _sectionIndex = index.clamp(0, total - 1);
      _seenSections.add(_sectionIndex);
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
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
    if (lesson.hasReading && !_readAllSections(lesson)) {
      nfToast(context, 'Open every reading tab before you submit.', error: true);
      _selectTab(_LessonTab.reading);
      return;
    }
    if (lesson.hasReading && !_readConfirmed) {
      nfToast(context, 'Confirm that you finished the reading.', error: true);
      _selectTab(_LessonTab.submit);
      return;
    }
    if (lesson.hasVideo &&
        lesson.videoUrls.any((url) => !_watchedVideos.contains(url))) {
      nfToast(context, 'Watch each video, then confirm you finished it.', error: true);
      _selectTab(_LessonTab.video);
      return;
    }
    if (lesson.hasQuiz &&
        lesson.quiz.any((q) => !_answers.containsKey(q.id))) {
      nfToast(context, 'Answer every quiz question.', error: true);
      _selectTab(_LessonTab.quiz);
      final missing = lesson.quiz.indexWhere((q) => !_answers.containsKey(q.id));
      if (missing >= 0) setState(() => _quizIndex = missing);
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
        _selectTab(_LessonTab.quiz);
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
    final tabs = _tabsFor(lesson);
    final activeTab = tabs.contains(_tab)
        ? _tab
        : (tabs.isEmpty ? _LessonTab.reading : tabs.first);
    final sections = _sections(lesson);

    return NfPage(
      controller: _scroll,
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
          const SizedBox(height: 10),
          Text(
            lesson.description!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: NfType.meta(size: 13.5),
          ),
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
        if (tabs.length > 1) ...[
          const SizedBox(height: 16),
          if (tabs.length <= 3)
            NfSegmented(
              labels: [for (final tab in tabs) _tabLabel(tab)],
              selected: tabs.indexOf(activeTab),
              onSelected: (i) => _selectTab(tabs[i]),
            )
          else
            NfFullBleed(
              child: NfChipBar(
                labels: [for (final tab in tabs) _tabLabel(tab)],
                selected: tabs.indexOf(activeTab),
                onSelected: (i) => _selectTab(tabs[i]),
              ),
            ),
        ],
        if (tabs.isEmpty) ...[
          const SizedBox(height: 16),
          const NfEmpty(
            icon: Icons.check_circle_outline_rounded,
            title: 'This module is done',
            message: 'There is no reading left to open.',
          ),
        ],
        if (activeTab == _LessonTab.reading && tabs.contains(_LessonTab.reading))
          ..._readingTab(lesson, sections, canAct, tabs),
        if (activeTab == _LessonTab.video) ..._videoTab(lesson, canAct, tabs),
        if (activeTab == _LessonTab.quiz) ..._quizTab(lesson, tabs),
        if (activeTab == _LessonTab.submit) ..._submitTab(lesson),
        if (lesson.requiredForSkills.isNotEmpty &&
            activeTab == _LessonTab.submit) ...[
          const SizedBox(height: 12),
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
        if (lesson.expiresAfterDays != null &&
            activeTab == _LessonTab.submit) ...[
          const SizedBox(height: 12),
          NfCard(
            child: Text(
              'This training expires ${lesson.expiresAfterDays} days after it is completed.',
              style: NfType.meta(size: 13.5),
            ),
          ),
        ],
        if (lesson.completedAt != null && !canAct) ...[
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
        const SizedBox(height: 96),
      ],
    );
  }

  List<_LessonTab> _tabsFor(TrainingLesson lesson) {
    return [
      if (lesson.hasReading) _LessonTab.reading,
      if (lesson.hasVideo) _LessonTab.video,
      if (lesson.hasQuiz && lesson.canSubmit) _LessonTab.quiz,
      if (lesson.canSubmit) _LessonTab.submit,
    ];
  }

  String _tabLabel(_LessonTab tab) => switch (tab) {
    _LessonTab.reading => 'Reading',
    _LessonTab.video => 'Video',
    _LessonTab.quiz => 'Quiz',
    _LessonTab.submit => 'Submit',
  };

  List<Widget> _readingTab(
    TrainingLesson lesson,
    List<TrainingSection> sections,
    bool canAct,
    List<_LessonTab> tabs,
  ) {
    if (sections.isEmpty) {
      return [
        const SizedBox(height: 18),
        const NfEmpty(
          icon: Icons.menu_book_outlined,
          title: 'No reading yet',
          message: 'Your coordinator has not added a lesson for this module.',
        ),
      ];
    }
    final index = _sectionIndex.clamp(0, sections.length - 1);
    final section = sections[index];
    final looksHtml = section.body.contains('<');
    final last = index == sections.length - 1;
    return [
      if (sections.length > 1) ...[
        const SizedBox(height: 16),
        NfFullBleed(
          child: NfChipBar(
            labels: [for (final s in sections) s.title],
            selected: index,
            onSelected: (i) => _selectSection(i, sections.length),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Issue ${index + 1} of ${sections.length}',
          style: NfType.meta(size: 13),
        ),
      ] else
        const SizedBox(height: 16),
      NfCard(
        child: looksHtml
            ? KhidmahHtml(section.body, textStyle: NfType.body(size: 14.5))
            : Text(section.body, style: NfType.body(size: 14.5)),
      ),
      if (sections.length > 1) ...[
        const SizedBox(height: 14),
        Row(
          children: [
            if (index > 0) ...[
              Expanded(
                child: NfButton(
                  label: 'Previous',
                  style: NfButtonStyle.outline,
                  height: 48,
                  onPressed: () => _selectSection(index - 1, sections.length),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: NfButton(
                label: last ? _nextAfterReading(lesson, tabs) : 'Next issue',
                height: 48,
                onPressed: () {
                  if (!last) {
                    _selectSection(index + 1, sections.length);
                    return;
                  }
                  final next = _nextTab(tabs, _LessonTab.reading);
                  if (next != null) _selectTab(next);
                },
              ),
            ),
          ],
        ),
      ] else if (canAct) ...[
        const SizedBox(height: 14),
        NfButton(
          label: _nextAfterReading(lesson, tabs),
          onPressed: () {
            final next = _nextTab(tabs, _LessonTab.reading);
            if (next != null) _selectTab(next);
          },
        ),
      ],
    ];
  }

  String _nextAfterReading(TrainingLesson lesson, List<_LessonTab> tabs) {
    final next = _nextTab(tabs, _LessonTab.reading);
    if (next == _LessonTab.video) return 'Continue to video';
    if (next == _LessonTab.quiz) return 'Continue to quiz';
    if (next == _LessonTab.submit) return 'Continue to submit';
    return 'Done reading';
  }

  List<Widget> _videoTab(
    TrainingLesson lesson,
    bool canAct,
    List<_LessonTab> tabs,
  ) {
    return [
      const SizedBox(height: 16),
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
      if (canAct)
        NfButton(
          label: lesson.hasQuiz ? 'Continue to quiz' : 'Continue to submit',
          onPressed: () {
            final next = _nextTab(tabs, _LessonTab.video);
            if (next != null) _selectTab(next);
          },
        ),
    ];
  }

  List<Widget> _quizTab(TrainingLesson lesson, List<_LessonTab> tabs) {
    final index = _quizIndex.clamp(0, lesson.quiz.length - 1);
    final question = lesson.quiz[index];
    final answered = lesson.quiz.where((q) => _answers.containsKey(q.id)).length;
    final last = index == lesson.quiz.length - 1;
    return [
      const SizedBox(height: 16),
      Text(
        'Question ${index + 1} of ${lesson.quiz.length} · $answered answered · pass mark ${lesson.passScore}%',
        style: NfType.meta(size: 13),
      ),
      const SizedBox(height: 10),
      NfFullBleed(
        child: NfChipBar(
          labels: [
            for (var i = 0; i < lesson.quiz.length; i++)
              _answers.containsKey(lesson.quiz[i].id) ? 'Q${i + 1} ✓' : 'Q${i + 1}',
          ],
          selected: index,
          onSelected: (i) => setState(() => _quizIndex = i),
        ),
      ),
      const SizedBox(height: 12),
      _QuizCard(
        index: index,
        question: question,
        selected: _answers[question.id],
        onSelect: (value) => setState(() => _answers[question.id] = value),
      ),
      if (_result != null && !_result!.passed) ...[
        const SizedBox(height: 12),
        NfCard(
          color: KhidmahColors.roseSoft,
          shadow: false,
          child: Text(
            'You scored ${_result!.score}%. Review the reading and try again.',
            style: NfType.body(size: 14),
          ),
        ),
      ],
      const SizedBox(height: 14),
      Row(
        children: [
          if (index > 0) ...[
            Expanded(
              child: NfButton(
                label: 'Previous',
                style: NfButtonStyle.outline,
                height: 48,
                onPressed: () => setState(() => _quizIndex = index - 1),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: NfButton(
              label: last ? 'Continue to submit' : 'Next question',
              height: 48,
              onPressed: () {
                if (!last) {
                  setState(() => _quizIndex = index + 1);
                  return;
                }
                final next = _nextTab(tabs, _LessonTab.quiz);
                if (next != null) _selectTab(next);
              },
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _submitTab(TrainingLesson lesson) {
    final sections = _sections(lesson);
    final readingReady = !lesson.hasReading ||
        (_readConfirmed && _readAllSections(lesson));
    final videosReady = !lesson.hasVideo ||
        lesson.videoUrls.every(_watchedVideos.contains);
    final quizReady =
        !lesson.hasQuiz || lesson.quiz.every((q) => _answers.containsKey(q.id));
    return [
      const SizedBox(height: 16),
      NfListCard(
        children: [
          if (lesson.hasReading)
            NfRow(
              leading: NfIconTile(
                icon: readingReady ? Icons.check_rounded : Icons.menu_book_outlined,
                tone: readingReady ? KhidmahTone.green : KhidmahTone.amber,
                size: 40,
                radius: 12,
              ),
              title: 'Reading',
              subtitle: sections.length > 1
                  ? '${_seenSections.length} of ${sections.length} issues opened'
                  : 'Confirm you finished the lesson.',
              chevron: false,
              onTap: () => _selectTab(_LessonTab.reading),
            ),
          if (lesson.hasVideo)
            NfRow(
              leading: NfIconTile(
                icon: videosReady
                    ? Icons.check_rounded
                    : Icons.play_circle_outline_rounded,
                tone: videosReady ? KhidmahTone.green : KhidmahTone.amber,
                size: 40,
                radius: 12,
              ),
              title: 'Video',
              subtitle: videosReady
                  ? 'Every required video is confirmed.'
                  : 'Watch and confirm each video.',
              chevron: false,
              onTap: () => _selectTab(_LessonTab.video),
            ),
          if (lesson.hasQuiz)
            NfRow(
              leading: NfIconTile(
                icon: quizReady ? Icons.check_rounded : Icons.quiz_outlined,
                tone: quizReady ? KhidmahTone.green : KhidmahTone.amber,
                size: 40,
                radius: 12,
              ),
              title: 'Quiz',
              subtitle: quizReady
                  ? 'Every question is answered.'
                  : 'Answer every question before you submit.',
              chevron: false,
              onTap: () => _selectTab(_LessonTab.quiz),
            ),
        ],
      ),
      if (lesson.hasReading) ...[
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _readConfirmed,
          onChanged: _readAllSections(lesson)
              ? (v) => setState(() => _readConfirmed = v ?? false)
              : null,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: KhidmahColors.night,
          title: Text(
            _readAllSections(lesson)
                ? 'I finished the reading.'
                : 'Open every reading tab first, then confirm.',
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
    ];
  }

  _LessonTab? _nextTab(List<_LessonTab> tabs, _LessonTab current) {
    final index = tabs.indexOf(current);
    if (index < 0 || index + 1 >= tabs.length) return null;
    return tabs[index + 1];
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
    return 'Open each tab, finish the steps, then submit.';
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
