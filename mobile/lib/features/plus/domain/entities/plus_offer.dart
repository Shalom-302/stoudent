/// Un avantage de l'abonnement STOODENT+.
class PlusBenefit {
  const PlusBenefit({required this.title, required this.detail});

  final String title;
  final String detail;
}

/// L'offre STOODENT+ telle qu'elle est présentée. Vitrine seulement : aucun
/// paiement n'est encore possible, l'API n'a pas de route d'abonnement.
class PlusOffer {
  const PlusOffer._();

  /// Prix de l'abonnement, en francs CFA par mois.
  static const int monthlyPriceFcfa = 1000;

  /// Le paiement Mobile Money n'est pas encore ouvert.
  static const bool paymentAvailable = false;

  static const String paymentSoonMessage =
      'Le paiement Mobile Money arrive bientôt.';

  static const List<PlusBenefit> benefits = [
    PlusBenefit(
      title: 'Tes questions passent en priorité',
      detail: 'Un professeur te répond en premier.',
    ),
    PlusBenefit(
      title: 'Corrigés détaillés pas à pas',
      detail: 'Chaque étape expliquée, pas seulement le résultat.',
    ),
    PlusBenefit(
      title: 'Annales hors ligne',
      detail: 'Tes sujets et corrigés restent lisibles sans connexion.',
    ),
    PlusBenefit(
      title: 'Parcours de révision par épreuve',
      detail: 'Un plan de révision pour chaque épreuve de ta filière.',
    ),
  ];
}
