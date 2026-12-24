import '../../../../core/utils/api_date.dart';
import '../../domain/entities/progress.dart';

/// Lecture JSON de la progression et des badges.
class ProgressModel {
  const ProgressModel._();

  static Map<String, dynamic> _map(dynamic json) =>
      json is Map ? json.cast<String, dynamic>() : <String, dynamic>{};

  static int _int(dynamic value, [int fallback = 0]) =>
      value is num ? value.toInt() : fallback;

  static String? _text(dynamic value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }

  static LevelProgress levelFromJson(dynamic json) {
    final data = _map(json);
    return LevelProgress(
      levelNumber: _int(data['level_number'], 1),
      totalXp: _int(data['total_xp']),
      xpIntoLevel: _int(data['xp_into_level']),
      xpForNextLevel: _int(data['xp_for_next_level']),
      progressPercent: _int(data['progress_percent']),
      title: _text(data['title']) ?? '',
    );
  }

  static LabProgress labFromJson(dynamic json) {
    final data = _map(json);
    return LabProgress(
      labSlug: '${data['lab_slug'] ?? ''}',
      labName: _text(data['lab_name']) ?? '',
      totalExperiments: _int(data['total_experiments']),
      completedExperiments: _int(data['completed_experiments']),
      progressPercent: _int(data['progress_percent']),
      xpEarned: _int(data['xp_earned']),
    );
  }

  static Progress fromJson(dynamic json) {
    final data = _map(json);
    final labs = data['labs'];
    return Progress(
      level: levelFromJson(data['level']),
      totalExperiments: _int(data['total_experiments']),
      completedExperiments: _int(data['completed_experiments']),
      inProgressExperiments: _int(data['in_progress_experiments']),
      averageScore: _int(data['average_score']),
      achievementsUnlocked: _int(data['achievements_unlocked']),
      labs: labs is List ? labs.map(labFromJson).toList() : const [],
    );
  }

  static Achievement achievementFromJson(dynamic json) {
    final data = _map(json);
    return Achievement(
      xId: '${data['x_id'] ?? ''}',
      name: _text(data['name']) ?? '',
      slug: '${data['slug'] ?? ''}',
      description: _text(data['description']),
      icon: _text(data['icon']) ?? '',
      xpReward: _int(data['xp_reward']),
      unlocked: data['unlocked'] == true,
      unlockedAt: parseApiDate(data['unlocked_at']),
    );
  }

  static List<Achievement> achievementsFromJson(dynamic json) =>
      json is List ? json.map(achievementFromJson).toList() : const [];
}
