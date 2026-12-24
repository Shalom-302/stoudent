import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/controllers/auth_controller.dart';
import '../community/presentation/screens/questions_feed_screen.dart';
import '../library/presentation/screens/library_screen.dart';
import '../notifications/presentation/controllers/notifications_controller.dart';
import '../notifications/presentation/screens/notifications_screen.dart';
import '../notifications/presentation/widgets/notifications_tab_icon.dart';
import '../profile/presentation/screens/profile_screen.dart';

/// Coquille de l'application connectée : les onglets et leur barre de
/// navigation.
///
/// AgentSys ajoute un onglet par parcours principal du cahier des charges
/// (5 au maximum pour un compte ordinaire). Un onglet réservé à un rôle est
/// inséré avec `if (user.isXxx)` dans les DEUX listes, au même rang.
class NavigationContainer extends ConsumerStatefulWidget {
  const NavigationContainer({super.key});

  @override
  ConsumerState<NavigationContainer> createState() =>
      _NavigationContainerState();
}

class _NavigationContainerState extends ConsumerState<NavigationContainer> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Lu ici pour que les onglets suivent un changement de rôle.
    ref.watch(authControllerProvider.select((s) => s.user));

    final screens = <Widget>[
      const QuestionsFeedScreen(),
      const LibraryScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    // Le nombre d'onglets peut changer avec le rôle : on reste dans les bornes.
    final selectedIndex =
        _selectedIndex < screens.length ? _selectedIndex : screens.length - 1;

    return Scaffold(
      // IndexedStack préserve l'état (position de scroll, filtres) de
      // chaque onglet quand on passe de l'un à l'autre.
      body: IndexedStack(index: selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          // Ouvrir l'onglet Notifications, c'est les lire : tout est marqué
          // comme lu et la pastille tombe à zéro.
          if (screens[index] is NotificationsScreen) {
            ref.read(notificationsControllerProvider.notifier).openTab();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Questions',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Bibliothèque',
          ),
          NavigationDestination(
            icon: NotificationsTabIcon(),
            selectedIcon: NotificationsTabIcon(selected: true),
            label: 'Notifications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
