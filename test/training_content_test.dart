import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/data/models/training_content.dart';

void main() {
  test('finds required videos in lesson text', () {
    final urls = extractTrainingVideos([
      'Watch this first: https://www.youtube.com/watch?v=abc123',
      'Then https://vimeo.com/12345 and notes.',
      'Ignore https://example.com/handbook',
    ]);
    expect(urls, [
      'https://www.youtube.com/watch?v=abc123',
      'https://vimeo.com/12345',
    ]);
  });

  test('public quiz keeps prompts and drops empty questions', () {
    final quiz = parsePublicQuiz([
      {
        'id': 'q1',
        'prompt': 'When do you wash your hands?',
        'options': ['At the start', 'Before cooking and after raw food'],
      },
      {'id': '', 'prompt': 'Missing id', 'options': ['A', 'B']},
    ]);
    expect(quiz, hasLength(1));
    expect(quiz.first.options, hasLength(2));
  });

  test('lesson paragraphs become separate reading sections', () {
    final sections = splitTrainingSections(
      'Events run safely when volunteers stay calm.\n\n'
      'Keep doors and walkways clear.\n\n'
      'If a child is lost, stay with them.',
    );
    expect(sections, hasLength(3));
    expect(sections.first.title, 'Events run safely…');
    expect(sections[1].body, 'Keep doors and walkways clear.');
  });

  test('markdown headings become reading tabs', () {
    final sections = splitTrainingSections(
      '# Door duty\nGreet people.\n\n# Lost children\nStay in a public area.',
    );
    expect(sections.map((s) => s.title), ['Door duty', 'Lost children']);
    expect(sections.last.body, 'Stay in a public area.');
  });

  test('html lessons stay one reading', () {
    final sections = splitTrainingSections('<p>One</p><p>Two</p>');
    expect(sections, hasLength(1));
    expect(sections.single.title, 'Reading');
  });

  test('lesson from the volunteer RPC hides nothing the page needs', () {
    final lesson = TrainingLesson.fromRpc({
      'id': 'm1',
      'organization_id': 'org-1',
      'name': 'Kitchen safety',
      'description': 'Read, then watch.',
      'content': 'Wash your hands.\nhttps://youtu.be/demo',
      'pass_score': 80,
      'requires_verification': true,
      'quiz': [
        {
          'id': 'q1',
          'prompt': 'Where do knives point?',
          'options': ['Toward you', 'Away from you'],
        },
      ],
      'record': {
        'status': 'pending',
        'completed_at': null,
        'quiz_score': null,
      },
    });
    expect(lesson.hasReading, isTrue);
    expect(lesson.hasVideo, isTrue);
    expect(lesson.hasQuiz, isTrue);
    expect(lesson.canSubmit, isTrue);
    expect(lesson.videoUrls.single, 'https://youtu.be/demo');
  });
}
