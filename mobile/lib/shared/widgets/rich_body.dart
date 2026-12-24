import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/config/app_theme.dart';

/// Nature d'un morceau du texte d'une question ou d'une réponse.
enum RichKind { text, inlineMath, displayMath, code }

/// Un morceau du texte : du texte brut, une formule LaTeX ou un bloc de code.
class RichSegment extends Equatable {
  const RichSegment(this.kind, this.content);

  const RichSegment.text(String content) : this(RichKind.text, content);
  const RichSegment.inlineMath(String tex) : this(RichKind.inlineMath, tex);
  const RichSegment.displayMath(String tex) : this(RichKind.displayMath, tex);
  const RichSegment.code(String code) : this(RichKind.code, code);

  final RichKind kind;

  /// Le texte, la formule sans ses `$`, ou le code sans ses ```.
  final String content;

  @override
  List<Object?> get props => [kind, content];
}

/// `$$…$$` (formule centrée) d'abord, puis `$…$` (en ligne, sur une seule
/// ligne et sans espace juste à l'intérieur des dollars) : « 590 000 $ » ou
/// un `$` isolé dans une phrase restent du texte.
final RegExp _mathPattern = RegExp(
  r'\$\$([\s\S]+?)\$\$|\$(?!\s)([^$\n]+?)(?<!\s)\$',
);

/// Au-delà, ce n'est plus une formule : on laisse le texte tel quel.
const int _maxFormulaLength = 500;

/// Découpe [text] : blocs de code entre ```, formules `$…$` et `$$…$$`,
/// le reste en texte brut (retours à la ligne conservés).
List<RichSegment> parseRichBody(String text) {
  final segments = <RichSegment>[];
  final parts = text.split('```');
  for (var i = 0; i < parts.length; i++) {
    final part = parts[i];
    if (i.isOdd) {
      // Première ligne = nom du langage (```python) : on la retire.
      final code = part.replaceFirst(RegExp(r'^\w*\r?\n'), '').trimRight();
      if (code.trim().isNotEmpty) segments.add(RichSegment.code(code));
      continue;
    }
    final prose = part.trim();
    if (prose.isEmpty) continue;

    var last = 0;
    void addText(int end) {
      if (end > last) segments.add(RichSegment.text(prose.substring(last, end)));
    }

    for (final match in _mathPattern.allMatches(prose)) {
      final display = match.group(1);
      final tex = display ?? match.group(2) ?? '';
      if (tex.length > _maxFormulaLength || tex.trim().isEmpty) continue;
      addText(match.start);
      segments.add(
        display != null
            ? RichSegment.displayMath(tex.trim())
            : RichSegment.inlineMath(tex.trim()),
      );
      last = match.end;
    }
    addText(prose.length);
  }
  return segments;
}

/// Texte d'une question ou d'une réponse : paragraphes, formules LaTeX
/// (`$…$` en ligne, `$$…$$` centrée) et blocs de code. Une formule invalide
/// s'affiche en texte brut.
class RichBody extends StatelessWidget {
  const RichBody({
    super.key,
    required this.text,
    this.style,
    this.selectable = false,
  });

  final String text;

  /// Style du texte courant (par défaut `bodyLarge` du thème).
  final TextStyle? style;

  /// Vrai sur la page d'une question : le texte peut être copié.
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final base = (style ?? Theme.of(context).textTheme.bodyLarge ?? const TextStyle())
        .copyWith(color: style?.color ?? AppColors.ink);
    final segments = parseRichBody(text);

    final blocks = <Widget>[];
    var inline = <RichSegment>[];

    void flushParagraph() {
      if (inline.isEmpty) return;
      // Autour d'une formule centrée ou d'un bloc de code, les retours à la
      // ligne du texte feraient un espace en double.
      final first = inline.first;
      if (first.kind == RichKind.text) {
        inline[0] = RichSegment.text(first.content.trimLeft());
      }
      final lastSegment = inline.last;
      if (lastSegment.kind == RichKind.text) {
        inline[inline.length - 1] =
            RichSegment.text(lastSegment.content.trimRight());
      }
      inline.removeWhere(
        (s) => s.kind == RichKind.text && s.content.isEmpty,
      );
      if (inline.isNotEmpty) blocks.add(_paragraph(inline, base));
      inline = <RichSegment>[];
    }

    for (final segment in segments) {
      switch (segment.kind) {
        case RichKind.text:
        case RichKind.inlineMath:
          inline.add(segment);
        case RichKind.displayMath:
          flushParagraph();
          blocks.add(_DisplayFormula(tex: segment.content, style: base));
        case RichKind.code:
          flushParagraph();
          blocks.add(_CodeBlock(code: segment.content));
      }
    }
    flushParagraph();

    if (blocks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          blocks[i],
        ],
      ],
    );
  }

  Widget _paragraph(List<RichSegment> segments, TextStyle base) {
    final spans = <InlineSpan>[
      for (final segment in segments)
        if (segment.kind == RichKind.text)
          TextSpan(text: segment.content)
        else
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            // Une formule ne se coupe pas : plus large que la ligne, elle
            // défile au lieu de déborder.
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _Formula(
                tex: segment.content,
                display: false,
                style: base,
              ),
            ),
          ),
    ];
    final span = TextSpan(style: base, children: spans);
    return selectable ? SelectableText.rich(span) : Text.rich(span);
  }
}

/// Une formule LaTeX ; si elle est invalide, son texte d'origine.
class _Formula extends StatelessWidget {
  const _Formula({
    required this.tex,
    required this.display,
    required this.style,
  });

  final String tex;
  final bool display;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Math.tex(
      tex,
      mathStyle: display ? MathStyle.display : MathStyle.text,
      textStyle: style.copyWith(fontSize: (style.fontSize ?? 15) + 1),
      onErrorFallback: (_) => Text(
        display ? '\$\$$tex\$\$' : '\$$tex\$',
        style: style,
      ),
    );
  }
}

/// Formule centrée, défilable si elle dépasse la largeur de l'écran.
class _DisplayFormula extends StatelessWidget {
  const _DisplayFormula({required this.tex, required this.style});

  final String tex;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: _Formula(tex: tex, display: true, style: style),
      ),
    );
  }
}

/// Bloc de code : fond sombre, chasse fixe, défilement horizontal.
class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: SelectableText(
          code,
          style: const TextStyle(
            // Police à chasse fixe du système : disponible hors ligne.
            fontFamily: 'monospace',
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.surface,
          ),
        ),
      ),
    );
  }
}
