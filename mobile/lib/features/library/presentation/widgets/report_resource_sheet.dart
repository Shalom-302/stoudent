import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/library.dart';
import '../../domain/usecases/library_usecases.dart';

/// Ce que le membre a choisi dans la feuille de signalement.
class ResourceReport {
  const ResourceReport(this.reason, this.details);

  final ReportReason reason;
  final String? details;
}

/// Ouvre la feuille « Signaler ce document » ; `null` si elle est refermée.
Future<ResourceReport?> showReportResourceSheet(BuildContext context) {
  return showModalBottomSheet<ResourceReport>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _ReportSheet(),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet();

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  ReportReason? _reason;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Signaler ce document', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Un administrateur regarde chaque signalement.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final reason in ReportReason.values)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _reason == reason
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: _reason == reason
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                title: Text(reason.label, style: textTheme.bodyLarge),
                onTap: () => setState(() => _reason = reason),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _details,
              maxLength: ReportResourceUseCase.detailsMax,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Précision (facultatif)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _reason == null
                  ? null
                  : () => Navigator.of(context).pop(
                        ResourceReport(_reason!, _details.text.trim()),
                      ),
              child: const Text('Signaler'),
            ),
          ],
        ),
      ),
    );
  }
}
