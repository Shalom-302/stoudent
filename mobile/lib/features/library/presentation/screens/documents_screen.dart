import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/library.dart';
import '../controllers/library_controllers.dart';
import '../widgets/report_resource_sheet.dart';
import '../widgets/resource_card.dart';

/// Écran « Documents » : les fiches d'une épreuve, les « autres documents »
/// d'une filière, ou tous les documents d'une filière hors BTS.
class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({
    super.key,
    required this.code,
    this.epreuve,
    this.other = false,
  });

  final String code;
  final String? epreuve;
  final bool other;

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late ResourceQuery _query;

  /// `x_id` de la fiche en cours d'ouverture.
  String? _openingXId;

  @override
  void initState() {
    super.initState();
    _query = ResourceQuery(
      filiere: widget.code,
      epreuve: widget.other ? null : widget.epreuve,
      other: widget.other,
    );
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 320) {
      ref.read(resourcesControllerProvider(_query).notifier).loadMore();
    }
  }

  void _apply(ResourceQuery query) => setState(() => _query = query);

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Compte l'ouverture, puis ouvre la page de l'hébergeur dans le navigateur.
  Future<void> _open(Resource resource) async {
    setState(() => _openingXId = resource.xId);
    final result = await ref
        .read(resourcesControllerProvider(_query).notifier)
        .open(resource);
    if (!mounted) return;
    setState(() => _openingXId = null);
    // Le lien de la fiche reste valable si le comptage a échoué.
    final url = result.match(
      (_) => resource.url,
      (opened) => opened.url.isEmpty ? resource.url : opened.url,
    );
    final uri = Uri.tryParse(url);
    var launched = false;
    if (uri != null) {
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        launched = false;
      }
    }
    if (!launched && mounted) {
      _toast('Impossible d’ouvrir ce lien sur cet appareil.');
    }
  }

  void _ask(Resource resource) {
    context.push(
      AppRoutes.askQuestionWith(
        title: resource.title,
        filiere: resource.isSharedShelf ? null : resource.filiere,
        subject: resource.subject,
      ),
    );
  }

  Future<void> _report(Resource resource) async {
    final report = await showReportResourceSheet(context);
    if (report == null || !mounted) return;
    final result = await ref
        .read(resourcesControllerProvider(_query).notifier)
        .report(resource, report.reason, report.details);
    if (!mounted) return;
    result.match(
      (failure) => _toast(failure.message),
      (_) => _toast('Merci, un admin va regarder.'),
    );
  }

  void _propose() {
    context.push(
      Uri(
        path: AppRoutes.proposeResource,
        queryParameters: {
          'filiere': widget.code,
          if (!widget.other && widget.epreuve != null)
            'subject': widget.epreuve!,
          if (_query.kind != null) 'kind': _query.kind!.apiValue,
        },
      ).toString(),
    );
  }

  String get _title {
    if (widget.other) return 'Autres documents';
    return widget.epreuve ?? AppConstants.filiereLabel(widget.code);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final list = ref.watch(resourcesControllerProvider(_query));
    // L'en-tête de l'épreuve (nature, coefficient) : facultatif, on s'en
    // passe si le programme de la filière n'est pas disponible.
    final programme =
        ref.watch(programmeFiliereControllerProvider(widget.code)).valueOrNull;
    final epreuve = widget.other ? null : programme?.epreuveNamed(widget.epreuve);

    Future<void> refresh() =>
        ref.read(resourcesControllerProvider(_query).notifier).refresh();

    final header = <Widget>[
      Text(_title, style: textTheme.headlineSmall),
      const SizedBox(height: 2),
      Text(
        [
          AppConstants.filiereLabel(widget.code),
          if (epreuve != null)
            'Épreuve ${epreuve.nature.apiValue} · coef ${epreuve.coefficient}',
        ].join(' · '),
        style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _search,
        textInputAction: TextInputAction.search,
        maxLength: 200,
        onSubmitted: (value) => _apply(_query.copyWith(search: value)),
        decoration: InputDecoration(
          hintText: 'Ex. : maths 2024, fiscalité, réseaux d’accès…',
          counterText: '',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _query.search == null
              ? null
              : IconButton(
                  tooltip: 'Effacer la recherche',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _search.clear();
                    _apply(_query.copyWith(search: ''));
                  },
                ),
        ),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _KindChip(
              label: 'Tout',
              selected: _query.kind == null,
              onTap: () => _apply(_query.copyWith(clearKind: true)),
            ),
            for (final kind in ResourceKind.values)
              _KindChip(
                label: kind.plural,
                selected: _query.kind == kind,
                onTap: () => _apply(_query.copyWith(kind: kind)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _YearMenu(
            year: _query.year,
            onPick: (year) => _apply(
              year == null
                  ? _query.copyWith(clearYear: true)
                  : _query.copyWith(year: year),
            ),
          ),
          _SortMenu(
            sort: _query.sort,
            onPick: (sort) => _apply(_query.copyWith(sort: sort)),
          ),
        ],
      ),
      const SizedBox(height: 10),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.code),
        actions: [
          IconButton(
            tooltip: 'Proposer un document',
            icon: const Icon(Icons.add_rounded),
            onPressed: _propose,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            ...header,
            ...list.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: LoadingSpinner(),
                ),
              ],
              error: (error, _) => [ErrorView(error: error, onRetry: refresh)],
              data: (data) => [
                if (data.items.isEmpty)
                  Center(
                    child: EmptyState(
                      icon: Icons.menu_book_outlined,
                      title: _query.search != null
                          ? 'Aucun document ne correspond. Essaie un autre mot.'
                          : 'Aucun document ici pour l’instant.',
                      message: 'Tu connais un bon document ? Propose-le.',
                      actionLabel: 'Proposer un document',
                      onAction: _propose,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      data.total == 1 ? '1 document' : '${data.total} documents',
                      style: textTheme.bodySmall,
                    ),
                  ),
                for (final resource in data.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ResourceCard(
                      resource: resource,
                      opening: _openingXId == resource.xId,
                      onOpen: () => _open(resource),
                      onAsk: () => _ask(resource),
                      onReport: () => _report(resource),
                    ),
                  ),
                if (data.isLoadingMore)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: LoadingSpinner(),
                  )
                else if (data.hasMore)
                  Column(
                    children: [
                      if (data.loadMoreError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            data.loadMoreError!,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall
                                ?.copyWith(color: AppColors.error),
                          ),
                        ),
                      OutlinedButton(
                        onPressed: () => ref
                            .read(resourcesControllerProvider(_query).notifier)
                            .loadMore(),
                        child: Text(
                          data.loadMoreError != null
                              ? 'Réessayer'
                              : 'Voir plus de documents',
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.surface : AppColors.ink,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

/// Filtre « Année » (session de l'examen).
class _YearMenu extends StatelessWidget {
  const _YearMenu({required this.year, required this.onPick});

  final int? year;
  final ValueChanged<int?> onPick;

  @override
  Widget build(BuildContext context) {
    final current = DateTime.now().year;
    return PopupMenuButton<int>(
      tooltip: 'Année de session',
      // 0 = toutes les années.
      onSelected: (value) => onPick(value == 0 ? null : value),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 0, child: Text('Toutes les années')),
        for (var y = current; y >= current - 11; y--)
          PopupMenuItem(value: y, child: Text('Session $y')),
      ],
      child: _MenuLabel(
        icon: Icons.event_outlined,
        label: year == null ? 'Toutes les années' : 'Session $year',
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.sort, required this.onPick});

  final ResourceSort sort;
  final ValueChanged<ResourceSort> onPick;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ResourceSort>(
      tooltip: 'Tri',
      onSelected: onPick,
      itemBuilder: (context) => [
        for (final s in ResourceSort.values)
          PopupMenuItem(value: s, child: Text(s.label)),
      ],
      child: _MenuLabel(icon: Icons.sort_rounded, label: sort.label),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.ink),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const Icon(Icons.arrow_drop_down_rounded, color: AppColors.ink),
        ],
      ),
    );
  }
}
