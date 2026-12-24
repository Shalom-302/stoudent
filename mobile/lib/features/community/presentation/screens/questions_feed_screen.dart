import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../controllers/feed_controller.dart';
import '../widgets/community_ui.dart';
import '../widgets/feed_card.dart';

/// Onglet « Questions » : le fil de la communauté, avec recherche, tri et
/// filtres (filière, matière, tag), en défilement infini.
class QuestionsFeedScreen extends ConsumerStatefulWidget {
  const QuestionsFeedScreen({super.key});

  @override
  ConsumerState<QuestionsFeedScreen> createState() =>
      _QuestionsFeedScreenState();
}

class _QuestionsFeedScreenState extends ConsumerState<QuestionsFeedScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _search.text = ref.read(feedFiltersProvider).search ?? '';
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Défilement infini : la page suivante part avant d'atteindre le bas.
  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 600) {
      ref.read(feedControllerProvider.notifier).loadMore();
    }
  }

  void _setFilters(FeedFilters Function(FeedFilters current) change) {
    final notifier = ref.read(feedFiltersProvider.notifier);
    final next = change(notifier.state);
    if (next == notifier.state) return;
    notifier.state = next;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    _setFilters((f) => f.withSearch(_search.text));
  }

  void _clearFilters() {
    _search.clear();
    _setFilters((f) => f.cleared());
  }

  Future<void> _open(String xId) async {
    await context.push(AppRoutes.questionDetailOf(xId));
    // Votes et commentaires faits sur la page se retrouvent dans le fil.
    if (mounted) {
      await ref.read(feedControllerProvider.notifier).refreshSilently();
    }
  }

  /// Ouvre une liste de choix ; renvoie la valeur choisie (`''` = aucun
  /// filtre), ou `null` si la feuille est fermée sans choisir.
  Future<String?> _pick({
    required String title,
    required String allLabel,
    required List<({String value, String label})> options,
    String? current,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        Widget tile(String value, String label) {
          final selected = (current ?? '') == value;
          return ListTile(
            dense: true,
            title: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            trailing: selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.of(context).pop(value),
          );
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(title, style: textTheme.titleMedium),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      tile('', allLabel),
                      for (final option in options)
                        tile(option.value, option.label),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickFiliere(CommunityMeta? meta, String? mine) async {
    final current = ref.read(feedFiltersProvider).filiere;
    // La filière du membre d'abord, puis celles où la communauté a écrit.
    final values = <String>[
      if (mine != null) mine,
      for (final f in meta?.filieres ?? const <String>[])
        if (mine == null || f.toLowerCase() != mine.toLowerCase()) f,
      if (current != null) current,
    ];
    final seen = <String>{};
    final picked = await _pick(
      title: 'Filière',
      allLabel: 'Toutes les filières',
      current: current,
      options: [
        for (final value in values)
          if (seen.add(value.toLowerCase()))
            (value: value, label: AppConstants.filiereLabel(value)),
      ],
    );
    if (picked != null) _setFilters((f) => f.withFiliere(picked));
  }

  Future<void> _pickSubject(CommunityMeta? meta) async {
    final picked = await _pick(
      title: 'Matière',
      allLabel: 'Toutes les matières',
      current: ref.read(feedFiltersProvider).subject,
      options: [
        for (final s in meta?.subjects ?? const <String>[])
          (value: s, label: s),
      ],
    );
    if (picked != null) _setFilters((f) => f.withSubject(picked));
  }

  Future<void> _pickTag(CommunityMeta? meta) async {
    final picked = await _pick(
      title: 'Tags populaires',
      allLabel: 'Tous les tags',
      current: ref.read(feedFiltersProvider).tag,
      options: [
        for (final t in meta?.tags ?? const <TagCount>[])
          (value: t.name, label: '#${t.name}  ×${t.count}'),
      ],
    );
    if (picked != null) _setFilters((f) => f.withTag(picked));
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(feedFiltersProvider);
    final feed = ref.watch(feedControllerProvider);
    final meta = ref.watch(communityMetaProvider).valueOrNull;
    final mine = ref
        .watch(authControllerProvider.select((s) => s.user?.filiere))
        ?.trim();
    final myFiliere = (mine == null || mine.isEmpty) ? null : mine;

    // Un tag choisi depuis la page d'une question remet le champ à jour.
    ref.listen(feedFiltersProvider.select((f) => f.search), (_, next) {
      if ((next ?? '') != _search.text.trim()) _search.text = next ?? '';
    });

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'ask-question',
        onPressed: () => context.push(AppRoutes.askQuestion),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Poser une question'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(communityMetaProvider);
          await ref.read(feedControllerProvider.notifier).reload();
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: _FeedHeader(
                filters: filters,
                total: feed.valueOrNull?.total,
                meta: meta,
                myFiliere: myFiliere,
                search: _search,
                onSearch: _submitSearch,
                onSort: (sort) => _setFilters((f) => f.withSort(sort)),
                onMyFiliere: () => _setFilters(
                  (f) => f.withFiliere(
                    _isMine(f.filiere, myFiliere) ? null : myFiliere,
                  ),
                ),
                onFiliere: () => _pickFiliere(meta, myFiliere),
                onSubject: () => _pickSubject(meta),
                onTag: () => _pickTag(meta),
                onClear: _clearFilters,
              ),
            ),
            ...feed.when<List<Widget>>(
              loading: () => const [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingSpinner(),
                ),
              ],
              error: (error, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(feedControllerProvider),
                  ),
                ),
              ],
              data: (state) => state.items.isEmpty
                  ? [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: EmptyState(
                            icon: Icons.forum_outlined,
                            title: _isMine(filters.filiere, myFiliere)
                                ? 'Pas encore de question en '
                                    '${AppConstants.filiereLabel(myFiliere!)}.'
                                : 'Aucune question ici pour l’instant.',
                            message: 'Sois le premier : pose la tienne.',
                            actionLabel: filters.hasAny
                                ? 'Voir toutes les questions'
                                : 'Poser une question',
                            onAction: filters.hasAny
                                ? _clearFilters
                                : () => context.push(AppRoutes.askQuestion),
                          ),
                        ),
                      ),
                    ]
                  : [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        sliver: SliverList.separated(
                          itemCount: state.items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final question = state.items[index];
                            return FeedCard(
                              key: ValueKey(question.xId),
                              question: question,
                              onOpen: () => _open(question.xId),
                              onTag: (tag) =>
                                  _setFilters((f) => f.withTag(tag)),
                            );
                          },
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _FeedFooter(
                          state: state,
                          onRetry: () => ref
                              .read(feedControllerProvider.notifier)
                              .loadMore(),
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _isMine(String? filiere, String? mine) =>
      filiere != null &&
      mine != null &&
      AppConstants.canonicalFiliere(filiere).toLowerCase() ==
          AppConstants.canonicalFiliere(mine).toLowerCase();
}

/// Titre, recherche, tri, filtres et chiffres de la communauté.
class _FeedHeader extends StatelessWidget {
  const _FeedHeader({
    required this.filters,
    required this.total,
    required this.meta,
    required this.myFiliere,
    required this.search,
    required this.onSearch,
    required this.onSort,
    required this.onMyFiliere,
    required this.onFiliere,
    required this.onSubject,
    required this.onTag,
    required this.onClear,
  });

  final FeedFilters filters;
  final int? total;
  final CommunityMeta? meta;
  final String? myFiliere;
  final TextEditingController search;
  final VoidCallback onSearch;
  final ValueChanged<QuestionSort> onSort;
  final VoidCallback onMyFiliere;
  final VoidCallback onFiliere;
  final VoidCallback onSubject;
  final VoidCallback onTag;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filiere = filters.filiere;
    final onMine = filiere != null &&
        myFiliere != null &&
        AppConstants.canonicalFiliere(filiere).toLowerCase() ==
            AppConstants.canonicalFiliere(myFiliere!).toLowerCase();

    final summary = [
      if (total != null) plural(total!, 'question') else '…',
      if (filters.subject != null) filters.subject!,
      if (filters.tag != null) 'tag #${filters.tag}',
      if (filters.search != null) '« ${filters.search} »',
    ].join(' · ');

    Widget row(List<Widget> children) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                children[i],
              ],
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                filiere != null
                    ? 'Questions · ${AppConstants.filiereLabel(filiere)}'
                    : 'Toutes les questions',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 2),
              Text(summary, style: textTheme.bodySmall),
              const SizedBox(height: 12),
              TextField(
                controller: search,
                maxLength: 200,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSearch(),
                decoration: InputDecoration(
                  hintText: 'Rechercher une question déjà posée…',
                  counterText: '',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    tooltip: 'Chercher',
                    onPressed: onSearch,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        row([
          for (final sort in QuestionSort.values)
            PillButton(
              label: sort.label,
              filled: filters.sort == sort,
              onPressed: () => onSort(sort),
            ),
        ]),
        const SizedBox(height: 8),
        row([
          if (myFiliere != null)
            PillButton(
              leading: const Icon(Icons.school_outlined),
              label: 'Ma filière · $myFiliere',
              filled: onMine,
              onPressed: onMyFiliere,
            ),
          PillButton(
            leading: const Icon(Icons.expand_more_rounded),
            label: filiere != null && !onMine ? filiere : 'Filière',
            selected: filiere != null && !onMine,
            onPressed: onFiliere,
          ),
          PillButton(
            leading: const Icon(Icons.expand_more_rounded),
            label: filters.subject ?? 'Matière',
            selected: filters.subject != null,
            onPressed: onSubject,
          ),
          PillButton(
            leading: const Icon(Icons.expand_more_rounded),
            label: filters.tag != null ? '#${filters.tag}' : 'Tag',
            selected: filters.tag != null,
            onPressed: onTag,
          ),
        ]),
        // Hors de la rangée défilante : toujours visible sur un petit écran.
        if (filters.hasAny)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Effacer les filtres'),
              ),
            ),
          ),
        if (meta != null && !filters.hasAny)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _CommunityStats(meta: meta!),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// « La communauté » : questions, réponses, membres.
class _CommunityStats extends StatelessWidget {
  const _CommunityStats({required this.meta});

  final CommunityMeta meta;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;
    Widget stat(String label, int value) => Expanded(
          child: Column(
            children: [
              Text(
                '$value',
                style: titleStyle?.copyWith(color: AppColors.surface),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.accentLight,
                ),
              ),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          stat('Questions', meta.questionCount),
          stat('Réponses', meta.answerCount),
          stat('Membres', meta.memberCount),
        ],
      ),
    );
  }
}

/// Bas du fil : chargement de la page suivante, nouvel essai, ou fin.
class _FeedFooter extends StatelessWidget {
  const _FeedFooter({required this.state, required this.onRetry});

  final FeedState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget child;
    if (state.loadingMore) {
      child = const SizedBox(height: 40, child: LoadingSpinner());
    } else if (state.loadMoreFailed) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'La suite n’a pas pu être chargée.',
            style: textTheme.bodySmall,
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      );
    } else if (state.hasMore) {
      child = TextButton(
        onPressed: onRetry,
        child: const Text('Voir plus de questions'),
      );
    } else {
      child = Text(
        'Tu as tout vu. Une question ? Pose-la.',
        style: textTheme.bodySmall,
      );
    }
    // La marge du bas laisse la place au bouton « Poser une question ».
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
      child: Center(child: child),
    );
  }
}
