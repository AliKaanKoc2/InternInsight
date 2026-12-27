import '../../data/models/experience.dart';

/// Interview facts for one organization, taken from all of its reviews.
class InterviewSummary {
  const InterviewSummary({
    required this.channel,
    required this.rounds,
    required this.difficulty,
  });

  /// The most common application channel.
  final String channel;

  /// Average number of rounds, rounded.
  final int rounds;

  /// Average difficulty from 1 to 5, rounded.
  final int difficulty;

  /// [experiences] must not be empty.
  factory InterviewSummary.of(List<Experience> experiences) {
    final channels = <String, int>{};
    var rounds = 0;
    var difficulty = 0;

    for (final experience in experiences) {
      final channel = experience.applicationChannel;
      if (channel.isNotEmpty) {
        channels[channel] = (channels[channel] ?? 0) + 1;
      }
      rounds += experience.interviewRounds;
      difficulty += _difficultyOf(experience.interviewDifficulty);
    }

    var common = '-';
    for (final entry in channels.entries) {
      if (entry.value > (channels[common] ?? 0)) common = entry.key;
    }

    return InterviewSummary(
      channel: common,
      rounds: (rounds / experiences.length).round(),
      difficulty: (difficulty / experiences.length).round(),
    );
  }

  static int _difficultyOf(String label) {
    if (label == 'Easy') return 2;
    if (label == 'Challenging') return 4;
    return 3;
  }
}
