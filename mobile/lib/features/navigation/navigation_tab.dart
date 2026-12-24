import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/controllers/auth_controller.dart';

/// Les onglets de l'application connectée, dans l'ordre de la barre.
enum AppTab { home, questions, library, notifications, profile }

/// L'onglet ouvert. Un écran peut en ouvrir un autre (l'accueil mène au fil
/// des questions ou à la bibliothèque) ; un changement de compte ramène à
/// l'accueil.
final navigationTabProvider = StateProvider<AppTab>((ref) {
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  return AppTab.home;
});
