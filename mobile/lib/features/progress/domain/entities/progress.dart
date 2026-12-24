import 'package:equatable/equatable.dart';

/// Place du membre sur l'échelle d'XP (`level` de `/students/me/progress`).
class LevelProgress extends Equatable {
  const LevelProgress({
    this.levelNumber = 1,
    this.totalXp = 0,
    this.xpIntoLevel = 0,
    this.xpForNextLevel = 0,
    this.progressPercent = 0,
    this.title = '',
  });

  final int levelNumber;
  final int totalXp;

  /// XP gagnés depuis le début du niveau courant.
  final int xpIntoLevel;

  /// XP qui manquent pour atteindre le niveau suivant.
  final int xpForNextLevel;

  /// Avancement dans le niveau, de 0 à 100.
  final int progressPercent;

  /// Titre du niveau, donné par le serveur (« Débutant », « Apprenti »…).
  final String title;

  /// Avancement borné entre 0 et 1, pour une barre de progression.
  double get fraction => (progressPercent.clamp(0, 100)) / 100;

  @override
  List<Object?> get props => [
        levelNumber,
        totalXp,
        xpIntoLevel,
        xpForNextLevel,
        progressPercent,
        title,
      ];
}

/// Avancement dans un labo (`labs[]`).
class LabProgress extends Equatable {
  const LabProgress({
    required this.labSlug,
    required this.labName,
    this.totalExperiments = 0,
    this.completedExperiments = 0,
    this.progressPercent = 0,
    this.xpEarned = 0,
  });

  final String labSlug;
  final String labName;
  final int totalExperiments;
  final int completedExperiments;
  final int progressPercent;
  final int xpEarned;

  double get fraction => (progressPercent.clamp(0, 100)) / 100;

  @override
  List<Object?> get props => [
        labSlug,
        labName,
        totalExperiments,
        completedExperiments,
        progressPercent,
        xpEarned,
      ];
}

/// Progression globale (`GET /students/me/progress`). L'API ne parle que du
/// labo virtuel : niveau d'XP, expériences, score moyen, badges obtenus.
class Progress extends Equatable {
  const Progress({
    this.level = const LevelProgress(),
    this.totalExperiments = 0,
    this.completedExperiments = 0,
    this.inProgressExperiments = 0,
    this.averageScore = 0,
    this.achievementsUnlocked = 0,
    this.labs = const [],
  });

  final LevelProgress level;
  final int totalExperiments;
  final int completedExperiments;
  final int inProgressExperiments;

  /// Moyenne des meilleurs scores des expériences validées, sur 100.
  final int averageScore;
  final int achievementsUnlocked;
  final List<LabProgress> labs;

  /// Vrai tant que le membre n'a rien commencé au labo.
  bool get labUntouched =>
      level.totalXp == 0 &&
      completedExperiments == 0 &&
      inProgressExperiments == 0;

  @override
  List<Object?> get props => [
        level,
        totalExperiments,
        completedExperiments,
        inProgressExperiments,
        averageScore,
        achievementsUnlocked,
        labs,
      ];
}

/// Un badge du mur (`GET /students/me/achievements`) : tout le catalogue,
/// les badges obtenus étant marqués.
class Achievement extends Equatable {
  const Achievement({
    required this.xId,
    required this.name,
    required this.slug,
    this.description,
    this.icon = '',
    this.xpReward = 0,
    this.unlocked = false,
    this.unlockedAt,
  });

  final String xId;
  final String name;
  final String slug;
  final String? description;

  /// Nom d'icône du catalogue (`trophy`, `waves`…), traduit à l'affichage.
  final String icon;
  final int xpReward;
  final bool unlocked;
  final DateTime? unlockedAt;

  @override
  List<Object?> get props =>
      [xId, name, slug, description, icon, xpReward, unlocked, unlockedAt];
}

/// Le mur de badges, rangé pour l'affichage.
class BadgeWall extends Equatable {
  const BadgeWall._(this.unlocked, this.locked);

  /// Obtenus d'abord (le plus récent en tête), puis à débloquer dans l'ordre
  /// du catalogue.
  factory BadgeWall.of(List<Achievement> achievements) {
    final unlocked = achievements.where((a) => a.unlocked).toList();
    // Tri stable : deux badges sans date gardent l'ordre du catalogue.
    final order = {
      for (var i = 0; i < unlocked.length; i++) unlocked[i].slug: i,
    };
    unlocked.sort((a, b) {
      final da = a.unlockedAt;
      final db = b.unlockedAt;
      if (da != null && db != null && da != db) return db.compareTo(da);
      if (da != null && db == null) return -1;
      if (da == null && db != null) return 1;
      return order[a.slug]!.compareTo(order[b.slug]!);
    });
    return BadgeWall._(
      List.unmodifiable(unlocked),
      List.unmodifiable(achievements.where((a) => !a.unlocked)),
    );
  }

  final List<Achievement> unlocked;
  final List<Achievement> locked;

  int get total => unlocked.length + locked.length;
  bool get isEmpty => total == 0;

  /// « 2 / 8 débloqués ».
  String get summary => '${unlocked.length} / $total '
      '${unlocked.length > 1 ? 'débloqués' : 'débloqué'}';

  @override
  List<Object?> get props => [unlocked, locked];
}

/// Tout ce que montre l'écran Progression : les deux réponses de l'API.
class ProgressOverview extends Equatable {
  const ProgressOverview({required this.progress, required this.badges});

  final Progress progress;
  final BadgeWall badges;

  @override
  List<Object?> get props => [progress, badges];
}
