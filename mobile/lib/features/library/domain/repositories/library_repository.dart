import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/library.dart';

/// Contrat du dépôt de la bibliothèque (programme officiel et documents).
abstract interface class LibraryRepository {
  /// Les 33 filières et leur couverture.
  Future<Either<Failure, ProgrammeOverview>> getOverview();

  /// Les épreuves officielles d'une filière.
  Future<Either<Failure, ProgrammeFiliere>> getFiliere(String code);

  Future<Either<Failure, ResourcePage>> getResources(
    ResourceQuery query, {
    required int page,
    required int size,
  });

  /// Compte une ouverture et renvoie l'adresse à ouvrir.
  Future<Either<Failure, OpenedResource>> openResource(String xId);

  /// Propose un document ; il sera publié après validation d'un admin.
  Future<Either<Failure, Unit>> proposeResource(ResourceDraft draft);

  /// Signale une fiche. Renvoie `true` si elle est masquée aussitôt.
  Future<Either<Failure, bool>> reportResource({
    required String xId,
    required ReportReason reason,
    String? details,
  });
}
