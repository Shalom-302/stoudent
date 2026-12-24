import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/shared/widgets/rich_body.dart';

void main() {
  group('Découpage du texte', () {
    test('texte brut : un seul morceau, retours à la ligne gardés', () {
      expect(
        parseRichBody('Bonjour,\nj’ai une question.'),
        const [RichSegment.text('Bonjour,\nj’ai une question.')],
      );
    });

    test('formule en ligne entre deux textes', () {
      expect(
        parseRichBody(r'Il faut $f_e > 2 f_{max}$ pour la voix.'),
        const [
          RichSegment.text('Il faut '),
          RichSegment.inlineMath(r'f_e > 2 f_{max}'),
          RichSegment.text(' pour la voix.'),
        ],
      );
    });

    test('formule centrée, même sur plusieurs lignes', () {
      expect(
        parseRichBody('Donc :\n\$\$a = \\frac{1}{5}\n\\times 9\$\$\nVoilà.'),
        const [
          RichSegment.text('Donc :\n'),
          RichSegment.displayMath('a = \\frac{1}{5}\n\\times 9'),
          RichSegment.text('\nVoilà.'),
        ],
      );
    });

    test('un montant ou un dollar isolé reste du texte', () {
      const price = r'Le livre coûte 20 $ et le cahier 5 $ environ.';
      expect(parseRichBody(price), const [RichSegment.text(price)]);
      const lone = r'Un seul $ dans la phrase.';
      expect(parseRichBody(lone), const [RichSegment.text(lone)]);
    });

    test('bloc de code : nom du langage retiré, dollars non interprétés', () {
      expect(
        parseRichBody('Voici :\n```python\nprix = "\$5\$"\nprint(prix)\n```\nMerci'),
        const [
          RichSegment.text('Voici :'),
          RichSegment.code('prix = "\$5\$"\nprint(prix)'),
          RichSegment.text('Merci'),
        ],
      );
    });

    test('bloc de code non fermé (extrait coupé) : tout le reste est du code', () {
      expect(
        parseRichBody('Essai :\n```sql\nSELECT *'),
        const [RichSegment.text('Essai :'), RichSegment.code('SELECT *')],
      );
    });

    test('une « formule » de plus de 500 caractères reste du texte', () {
      final long = '\$${'x' * 501}\$';
      expect(parseRichBody(long), [RichSegment.text(long)]);
    });

    test('texte vide : rien', () {
      expect(parseRichBody('   \n '), isEmpty);
    });
  });

  testWidgets('une formule invalide s’affiche en texte brut', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RichBody(text: r'Avant $\frac{1}{$ après, et $x^2$ ici.'),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(r'$\frac{1}{$'), findsOneWidget);
  });
}
