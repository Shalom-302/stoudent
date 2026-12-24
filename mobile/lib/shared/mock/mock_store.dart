import '../../features/auth/domain/entities/auth_user.dart';
import 'mock_community.dart';
import 'mock_library.dart';
import 'mock_profile.dart';
import 'mock_progress.dart';

/// « Base de données » en mémoire partagée par toutes les *datasources*
/// simulées (`AppEnvironment.useMockData == true`).
///
/// Un seul magasin pour toute l'app : ce qu'un écran crée se retrouve dans
/// les autres. Les données sont perdues au redémarrage. Les identifiants
/// sont des ENTIERS, comme ceux du backend.
///
/// AgentSys y ajoute une liste par entité du domaine, pré-remplie d'exemples
/// réalistes, pour que l'app soit démontrable SANS backend.
class MockStore {
  MockStore._();

  static final MockStore instance = MockStore._();

  /// Utilisateur connecté en mode simulé (`null` = personne, ou application
  /// redémarrée : la session vient alors du stockage de l'appareil).
  AuthUser? currentUser;

  /// Communauté : membres, questions, réponses, votes, commentaires
  /// (`mock_community.dart`). Réaffectable pour repartir d'un jeu neuf.
  late MockCommunity community = MockCommunity();

  /// Bibliothèque : programme des 33 filières et fiches de documents
  /// (`mock_library.dart`).
  late MockLibrary library = MockLibrary();

  /// Profils, mots de passe et notifications des comptes de démonstration
  /// (`mock_profile.dart`). Les notifications renvoient aux questions de
  /// [community].
  late MockProfile profile = MockProfile(community);

  /// Progression et badges des comptes de démonstration
  /// (`mock_progress.dart`).
  late MockProgress progress = MockProgress();

  int _sequence = 100;

  /// Prochain identifiant libre pour un objet créé en mode simulé.
  int nextId() => _sequence++;
}
