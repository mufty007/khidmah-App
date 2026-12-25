/// Lesson pieces a volunteer works through: reading, video, then quiz.
library;

/// One readable piece of a lesson, usually a heading or a short paragraph.
class TrainingSection {
  const TrainingSection({required this.title, required this.body});

  final String title;
  final String body;
}

class TrainingQuizQuestion {
  const TrainingQuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
  });

  final String id;
  final String prompt;
  final List<String> options;

  factory TrainingQuizQuestion.fromMap(Map<String, dynamic> m) {
    final options = m['options'];
    return TrainingQuizQuestion(
      id: (m['id'] as String?)?.trim() ?? '',
      prompt: (m['prompt'] as String?)?.trim() ?? '',
      options: options is List
          ? options.map((o) => o.toString()).where((o) => o.trim().isNotEmpty).toList()
          : const [],
    );
  }
}

class TrainingLesson {
  const TrainingLesson({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.passScore,
    required this.requiresVerification,
    this.description,
    this.content,
    this.quiz = const [],
    this.requiredForSkills = const [],
    this.expiresAfterDays,
    this.status,
    this.completedAt,
    this.expiresAt,
    this.quizScore,
    this.verifiedBy,
  });

  final String id;
  final String organizationId;
  final String name;
  final String? description;
  final String? content;
  final List<TrainingQuizQuestion> quiz;
  final int passScore;
  final bool requiresVerification;
  final List<String> requiredForSkills;
  final int? expiresAfterDays;
  final String? status;
  final DateTime? completedAt;
  final DateTime? expiresAt;
  final int? quizScore;
  final String? verifiedBy;

  String get readingText {
    final lesson = content?.trim() ?? '';
    if (lesson.isNotEmpty) return lesson;
    return description?.trim() ?? '';
  }

  List<String> get videoUrls => extractTrainingVideos([
    content,
    description,
  ]);

  bool get hasReading => readingText.isNotEmpty;
  bool get hasQuiz => quiz.isNotEmpty;
  bool get hasVideo => videoUrls.isNotEmpty;

  bool get expired =>
      status == 'expired' ||
      (expiresAt != null && expiresAt!.isBefore(DateTime.now()));

  bool get passed =>
      !expired &&
      (completedAt != null || status == 'completed' || status == 'verified');

  bool get verified =>
      passed &&
      (status == 'verified' || status == 'completed' || verifiedBy != null);

  bool get awaitingVerification => passed && !verified;

  bool get canSubmit => !passed || expired;

  factory TrainingLesson.fromRpc(Map<String, dynamic> m) {
    final record = m['record'];
    final rec = record is Map ? Map<String, dynamic>.from(record) : null;
    final skills = m['required_for_skills'];
    return TrainingLesson(
      id: m['id'] as String,
      organizationId: (m['organization_id'] as String?) ?? '',
      name: (m['name'] as String?)?.trim().isNotEmpty == true
          ? (m['name'] as String).trim()
          : 'Training',
      description: _text(m['description']),
      content: _text(m['content']),
      quiz: parsePublicQuiz(m['quiz']),
      passScore: (m['pass_score'] as num?)?.toInt() ?? 80,
      requiresVerification: m['requires_verification'] != false,
      requiredForSkills: skills is List
          ? skills.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : const [],
      expiresAfterDays: (m['expires_after_days'] as num?)?.toInt(),
      status: rec?['status'] as String?,
      completedAt: _time(rec?['completed_at']),
      expiresAt: _time(rec?['expires_at']),
      quizScore: (rec?['quiz_score'] as num?)?.toInt(),
      verifiedBy: rec?['verified_by'] as String?,
    );
  }
}

class TrainingSubmitResult {
  const TrainingSubmitResult({
    required this.passed,
    required this.score,
    required this.passScore,
    required this.requiresVerification,
    this.alreadyComplete = false,
    this.status,
    this.correct,
    this.total,
  });

  final bool passed;
  final bool alreadyComplete;
  final int score;
  final int passScore;
  final bool requiresVerification;
  final String? status;
  final int? correct;
  final int? total;

  factory TrainingSubmitResult.fromMap(Map<String, dynamic> m) =>
      TrainingSubmitResult(
        passed: m['passed'] == true,
        alreadyComplete: m['already_complete'] == true,
        score: (m['score'] as num?)?.toInt() ?? 0,
        passScore: (m['pass_score'] as num?)?.toInt() ?? 80,
        requiresVerification: m['requires_verification'] != false,
        status: m['status'] as String?,
        correct: (m['correct'] as num?)?.toInt(),
        total: (m['total'] as num?)?.toInt(),
      );
}

/// Splits a lesson into short sections so a volunteer can move through
/// one issue at a time. HTML stays as a single reading.
List<TrainingSection> splitTrainingSections(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return const [];
  if (text.contains('<') && text.contains('>')) {
    return [TrainingSection(title: 'Reading', body: text)];
  }

  final headed = _splitByHeadings(text);
  if (headed.length >= 2) return headed;

  final paragraphs = text
      .split(RegExp(r'\n\s*\n'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (paragraphs.length < 2) {
    return [TrainingSection(title: 'Reading', body: text)];
  }
  return [
    for (var i = 0; i < paragraphs.length; i++)
      TrainingSection(
        title: trainingSectionTitle(paragraphs[i], i),
        body: paragraphs[i],
      ),
  ];
}

String trainingSectionTitle(String body, int index) {
  final firstLine = body.split('\n').first.trim();
  final heading = firstLine.replaceFirst(RegExp(r'^#{1,3}\s+'), '');
  final sentence = heading.split(RegExp(r'[.!?]')).first.trim();
  final source = sentence.isNotEmpty ? sentence : heading;
  if (source.isEmpty) return 'Part ${index + 1}';
  if (source.length <= 22) return source;
  final cut = source.substring(0, 22);
  final space = cut.lastIndexOf(' ');
  final clipped = (space >= 10 ? cut.substring(0, space) : cut).trim();
  return '$clipped…';
}

List<TrainingSection> _splitByHeadings(String text) {
  final heading = RegExp(r'^#{1,3}\s+(.+)$', multiLine: true);
  final matches = heading.allMatches(text).toList();
  if (matches.isEmpty) return const [];

  final sections = <TrainingSection>[];
  final lead = text.substring(0, matches.first.start).trim();
  if (lead.isNotEmpty) {
    sections.add(TrainingSection(title: trainingSectionTitle(lead, 0), body: lead));
  }
  for (var i = 0; i < matches.length; i++) {
    final title = matches[i].group(1)!.trim();
    final start = matches[i].end;
    final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
    final body = text.substring(start, end).trim();
    sections.add(
      TrainingSection(
        title: title.isEmpty ? 'Part ${sections.length + 1}' : title,
        body: body.isEmpty ? title : body,
      ),
    );
  }
  return sections;
}

List<TrainingQuizQuestion> parsePublicQuiz(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((item) => TrainingQuizQuestion.fromMap(Map<String, dynamic>.from(item)))
      .where((q) => q.id.isNotEmpty && q.prompt.isNotEmpty && q.options.length >= 2)
      .toList();
}

final _urlPattern = RegExp(
  r'''(?:https?:\/\/|www\.)[^\s<>"')\]]+''',
  caseSensitive: false,
);

List<String> extractTrainingVideos(Iterable<String?> sources) {
  final found = <String>[];
  final seen = <String>{};
  for (final source in sources) {
    if (source == null || source.trim().isEmpty) continue;
    for (final match in _urlPattern.allMatches(source)) {
      var url = match.group(0)!.replaceAll(RegExp(r'[.,;:]+$'), '');
      if (url.toLowerCase().startsWith('www.')) url = 'https://$url';
      if (!isTrainingVideoUrl(url)) continue;
      final key = url.toLowerCase();
      if (seen.add(key)) found.add(url);
    }
  }
  return found;
}

bool isTrainingVideoUrl(String url) {
  final value = url.toLowerCase();
  return value.contains('youtube.com/') ||
      value.contains('youtu.be/') ||
      value.contains('vimeo.com/') ||
      value.contains('youtube-nocookie.com/') ||
      RegExp(r'\.(mp4|webm|mov|m4v)(\?|$)').hasMatch(value);
}

String? _text(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _time(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}
