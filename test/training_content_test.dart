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
