import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/community_enums.dart';
import '../providers/community_providers.dart';
import 'community_ui.dart';

/// Ouvre le signalement d'un contenu (question, réponse, commentaire, ou
/// document de la bibliothèque) : motif, précisions facultatives.
Future<void> showReportSheet(
  BuildContext context, {
  required ReportTarget target,
  required String xId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ReportSheet(target: target, xId: xId),
  );
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.target, required this.xId});

  final ReportTarget target;
  final String xId;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _details = TextEditingController();
  ReportReason _reason = ReportReason.spam;
  bool _pending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pending) return;
    setState(() => _pending = true);
    final result = await ref.read(reportContentUseCaseProvider)(
      (
        target: widget.target,
        xId: widget.xId,
        reason: _reason,
        details: _details.text,
      ),
    );
    if (!mounted) return;
    setState(() => _pending = false);
    result.fold(
      (failure) => showCommunityFailure(context, failure),
      (hidden) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.of(context).pop();
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                hidden
                    ? 'Merci. Ce contenu est masqué en attendant la modération.'
                    : 'Merci, la modération va regarder.',
              ),
            ),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pourquoi signaler ?', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              for (final reason in ReportReason.offeredFor(widget.target))
                RadioListTile<ReportReason>(
                  value: reason,
                  groupValue: _reason,
                  onChanged: (value) =>
                      setState(() => _reason = value ?? _reason),
                  title: Text(reason.label),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _details,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Précisions (facultatif)',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _pending ? null : _submit,
                      child: Text(_pending ? 'Envoi…' : 'Envoyer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
