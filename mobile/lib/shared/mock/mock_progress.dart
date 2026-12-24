import '../../features/progress/domain/entities/progress.dart';

/// Progression et badges de démonstration, rangés par identifiant de compte
/// (`AuthUser.id`) : 1 pour Awa (RIT, BTS 2), qui a validé deux expériences
/// du Labo Signal. Les autres comptes n'ont encore rien commencé.
///
/// Mêmes valeurs que le serveur : catalogue de badges et échelle d'XP du
/// backend (`seeder/signallab.py`, `service/gamification.py`).
class MockProgress {
  static const int awaId = 1;

  /// XP pour passer du niveau n au niveau n+1 : `xpStep × n`.
  static const int xpStep = 250;

  static const List<(int, String)> _titles = [
    (1, 'Débutant'),
    (3, 'Apprenti'),
    (5, 'Technicien'),
    (8, 'Ingénieur du signal'),
    (12, 'Expert'),
    (20, 'Maître du signal'),
  ];

  /// XP cumulés nécessaires pour ATTEINDRE [levelNumber] (niveau 1 = 0).
  static int xpThreshold(int levelNumber) {
    final n = (levelNumber < 1 ? 1 : levelNumber) - 1;
    return xpStep * n * (n + 1) ~/ 2;
  }

  /// L'échelle d'XP du serveur (`level_detail`).
  static LevelProgress levelFor(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;
    var level = 1;
    while (xpThreshold(level + 1) <= xp) {
      level++;
    }
    final floor = xpThreshold(level);
    final ceiling = xpThreshold(level + 1);
    var title = _titles.first.$2;
    for (final (threshold, name) in _titles) {
      if (level >= threshold) title = name;
    }
    return LevelProgress(
      levelNumber: level,
      totalXp: xp,
      xpIntoLevel: xp - floor,
      xpForNextLevel: ceiling - xp,
      progressPercent: (100 * (xp - floor) / (ceiling - floor)).round(),
      title: title,
    );
  }

  /// Le catalogue des badges (slug, nom, description, icône, XP).
  static const List<(String, String, String, String, int)> _catalogue = [
    (
      'premiers-pas',
      'Premiers pas',
      'Valider une première expérience.',
      'footprints',
      25,
    ),
    (
      'fourier-explorer',
      'Fourier Explorer',
      'Reconstruire une onde carrée à partir de ses harmoniques.',
      'waves',
      50,
    ),
    (
      'spectrum-hunter',
      'Spectrum Hunter',
      'Lire un spectre et identifier ses raies.',
      'activity',
      50,
    ),
    (
      'gardien-de-nyquist',
      'Gardien de Nyquist',
      'Diagnostiquer un repliement et corriger la fréquence '
          'd’échantillonnage.',
      'shield-check',
      60,
    ),
    (
      'maitre-des-filtres',
      'Maître des filtres',
      'Maîtriser les quatre familles de filtres.',
      'sliders-horizontal',
      60,
    ),
    (
      'signal-lab-complet',
      'Labo Signal complet',
      'Terminer toutes les expériences publiées du labo Signal.',
      'trophy',
      150,
    ),
    (
      'sans-faute',
      'Sans faute',
      'Obtenir 100 % à une expérience.',
      'target',
      75,
    ),
    (
      'mille-xp',
      '1000 XP',
      'Accumuler 1000 points d’expérience.',
      'zap',
      0,
    ),
  ];

  /// Badges obtenus : compte → slug → date.
  final Map<int, Map<String, DateTime>> _unlocked = {
    awaId: {
      'premiers-pas': DateTime(2026, 11, 18, 17, 40),
      'fourier-explorer': DateTime(2026, 12, 9, 19, 5),
    },
  };

  /// Progression des comptes qui ont commencé. Awa : deux expériences
  /// validées (150 XP chacune) et deux badges (25 + 50 XP) = 375 XP.
  late final Map<int, Progress> _progress = {
    awaId: Progress(
      level: levelFor(375),
      totalExperiments: 7,
      completedExperiments: 2,
      inProgressExperiments: 1,
      averageScore: 86,
      achievementsUnlocked: _unlocked[awaId]!.length,
      labs: const [
        LabProgress(
          labSlug: 'signal-lab',
          labName: 'Labo Signal',
          totalExperiments: 7,
          completedExperiments: 2,
          progressPercent: 29,
          xpEarned: 300,
        ),
        LabProgress(labSlug: 'telecom-lab', labName: 'Labo Télécom'),
      ],
    ),
  };

  /// La progression du compte [userId] ; à zéro s'il n'a rien commencé.
  Progress progressOf(int userId) {
    return _progress[userId] ??
        Progress(
          level: levelFor(0),
          totalExperiments: 7,
          labs: const [
            LabProgress(
              labSlug: 'signal-lab',
              labName: 'Labo Signal',
              totalExperiments: 7,
            ),
            LabProgress(labSlug: 'telecom-lab', labName: 'Labo Télécom'),
          ],
        );
  }

  /// Tout le catalogue, les badges de [userId] marqués comme obtenus.
  List<Achievement> achievementsOf(int userId) {
    final unlocked = _unlocked[userId] ?? const <String, DateTime>{};
    return [
      for (final (slug, name, description, icon, xp) in _catalogue)
        Achievement(
          xId: 'demobadge-$slug',
          name: name,
          slug: slug,
          description: description,
          icon: icon,
          xpReward: xp,
          unlocked: unlocked.containsKey(slug),
          unlockedAt: unlocked[slug],
        ),
    ];
  }
}
