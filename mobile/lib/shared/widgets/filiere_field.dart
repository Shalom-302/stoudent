import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';
import '../../core/constants/app_constants.dart';

/// Champ « Filière » : saisie libre (université, prépa, école) avec, au
/// bout du champ, la liste des 33 filières officielles du BTS. La valeur
/// retenue pour une filière BTS est son CODE (`RIT`).
class FiliereField extends StatelessWidget {
  const FiliereField({
    super.key,
    required this.controller,
    this.label = 'Filière',
    this.helperText,
    this.required = true,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;

  /// Si vrai, le validateur refuse un champ vide.
  final bool required;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  Future<void> _pick(BuildContext context) async {
    final code = await showFilierePicker(context);
    if (code == null) return;
    controller.text = code;
    onChanged?.call(code);
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLength: 100,
      textInputAction: TextInputAction.next,
      onChanged: onChanged,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return required ? 'Indique ta filière.' : null;
        if (text.length < 2) return 'Filière trop courte.';
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Ex. RIT, IDA, FCGE…',
        helperText: helperText,
        helperMaxLines: 2,
        counterText: '',
        prefixIcon: const Icon(Icons.school_outlined),
        suffixIcon: IconButton(
          icon: const Icon(Icons.list_rounded),
          tooltip: 'Choisir dans la liste du BTS',
          onPressed: enabled ? () => _pick(context) : null,
        ),
      ),
    );
  }
}

/// Ouvre la liste des filières du BTS ; renvoie le code choisi.
Future<String?> showFilierePicker(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _FilierePickerSheet(),
  );
}

class _FilierePickerSheet extends StatefulWidget {
  const _FilierePickerSheet();

  @override
  State<_FilierePickerSheet> createState() => _FilierePickerSheetState();
}

class _FilierePickerSheetState extends State<_FilierePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final query = _query.trim().toLowerCase();
    bool matches(Filiere f) =>
        query.isEmpty ||
        f.code.toLowerCase().contains(query) ||
        f.name.toLowerCase().contains(query);
    final industrial =
        AppConstants.btsFilieres.where((f) => f.industrial && matches(f));
    final tertiary =
        AppConstants.btsFilieres.where((f) => !f.industrial && matches(f));

    List<Widget> group(String title, Iterable<Filiere> items) => [
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Text(
                title,
                style: textTheme.labelLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          for (final f in items)
            ListTile(
              dense: true,
              title: Text(f.code, style: textTheme.titleSmall),
              subtitle: Text(f.name),
              onTap: () => Navigator.of(context).pop(f.code),
            ),
        ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                autofocus: false,
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Chercher une filière du BTS',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: industrial.isEmpty && tertiary.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Aucune filière du BTS ne correspond. Tu peux '
                          'écrire la tienne directement dans le champ.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  : ListView(
                      children: [
                        ...group('Filières industrielles', industrial),
                        ...group('Filières tertiaires', tertiary),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
