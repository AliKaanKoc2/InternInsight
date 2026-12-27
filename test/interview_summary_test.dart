import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/screens/organizations/interview_summary.dart';

void main() {
  Experience review(String channel, int rounds, String difficulty) =>
      Experience.fromMap('$channel-$rounds', {
        'applicationChannel': channel,
        'interviewRounds': rounds,
        'interviewDifficulty': difficulty,
      });

  test('uses every review, not only the first one', () {
    final summary = InterviewSummary.of([
      review('Referral', 1, 'Easy'),
      review('LinkedIn', 3, 'Challenging'),
      review('LinkedIn', 5, 'Challenging'),
    ]);

    expect(summary.channel, 'LinkedIn');
    expect(summary.rounds, 3);
    expect(summary.difficulty, 3);
  });

  test('a review without a channel shows a dash', () {
    expect(InterviewSummary.of([review('', 0, '')]).channel, '-');
  });
}
