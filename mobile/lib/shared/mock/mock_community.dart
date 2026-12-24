import '../../features/community/domain/entities/author.dart';

/// Jeu de démonstration de la communauté (section 9 du contrat) : membres,
/// questions, réponses, votes nommés et commentaires, modifiables en mémoire
/// par `CommunityMockDataSource`.
///
/// Les votes sont gardés PAR PSEUDO : la même donnée sert « qui a aimé »,
/// le score et le vote du membre connecté, quel que soit le compte de
/// démonstration ouvert.

class MockComment {
  MockComment({
    required this.xId,
    required this.author,
    required this.body,
    required this.createdAt,
  });

  final String xId;
  final String author;
  final String body;
  final DateTime createdAt;
}

class MockAnswer {
  MockAnswer({
    required this.xId,
    required this.author,
    required this.body,
    required this.createdAt,
    this.imageUrl,
    this.isAccepted = false,
    this.teacherEndorsed = false,
    this.edited = false,
    Map<String, int>? votes,
    Set<String>? thanks,
    List<MockComment>? comments,
  })  : votes = votes ?? {},
        thanks = thanks ?? {},
        comments = comments ?? [];

  final String xId;
  final String author;
  String body;
  String? imageUrl;
  final DateTime createdAt;
  bool isAccepted;
  bool teacherEndorsed;
  bool edited;

  /// Pseudo → -1 ou 1, du plus ancien au plus récent.
  final Map<String, int> votes;

  /// Pseudos de ceux qui ont dit « Merci ».
  final Set<String> thanks;
  final List<MockComment> comments;

  int get score => votes.values.fold(0, (sum, v) => sum + v);
}

class MockQuestion {
  MockQuestion({
    required this.xId,
    required this.author,
    required this.title,
    required this.body,
    required this.filiere,
    required this.createdAt,
    this.subject,
    List<String>? tags,
    this.imageUrl,
    this.viewCount = 0,
    this.shareCount = 0,
    this.edited = false,
    Map<String, int>? votes,
    List<MockAnswer>? answers,
    List<MockComment>? comments,
  })  : tags = tags ?? [],
        votes = votes ?? {},
        answers = answers ?? [],
        comments = comments ?? [];

  final String xId;
  final String author;
  String title;
  String body;
  String filiere;
  String? subject;
  List<String> tags;
  String? imageUrl;
  final DateTime createdAt;
  int viewCount;
  int shareCount;
  bool edited;
  final Map<String, int> votes;
  final List<MockAnswer> answers;
  final List<MockComment> comments;

  int get score => votes.values.fold(0, (sum, v) => sum + v);

  /// Dernière activité : la question ou sa réponse la plus récente.
  DateTime get lastActivity => answers.fold(
        createdAt,
        (latest, a) => a.createdAt.isAfter(latest) ? a.createdAt : latest,
      );
}

class MockCommunity {
  MockCommunity() {
    _seed();
  }

  /// Pseudos des deux comptes de démonstration.
  static const String studentPseudo = 'Awa';
  ///
  /// Ce sont ceux des comptes de la datasource simulée de l'authentification
  /// (`AuthRemoteDataSourceMock.demoAccounts`) : un pseudo différent ferait
  /// du professeur connecté un inconnu de ses propres réponses.
  static const String teacherPseudo = 'Prof. Koné';

  /// Photo de démonstration : aucun réseau requis, l'application affiche à
  /// la place un énoncé dessiné (voir `PostImage`).
  static const String demoImage = 'mock://exercice-amortissement';

  final Map<String, Author> members = {
    for (final a in const [
      Author(
        pseudo: studentPseudo,
        filiere: 'RIT',
        level: 'BTS 2',
        reputation: 85,
      ),
      Author(
        pseudo: teacherPseudo,
        filiere: 'RIT',
        reputation: 420,
        isTeacher: true,
      ),
      Author(pseudo: 'Yao', filiere: 'IDA', level: 'BTS 2', reputation: 132),
      Author(pseudo: 'Mariam', filiere: 'FCGE', level: 'BTS 1', reputation: 64),
      Author(pseudo: 'Ibrahim', filiere: 'ELT', level: 'BTS 2', reputation: 97),
      Author(pseudo: 'Fatou', filiere: 'GEC', level: 'BTS 1', reputation: 41),
      Author(pseudo: 'Serge', filiere: 'IDA', level: 'BTS 1', reputation: 23),
      Author(pseudo: 'Aïcha', filiere: 'RIT', level: 'BTS 1', reputation: 58),
      Author(pseudo: 'Kouadio', filiere: 'FCGE', level: 'BTS 2', reputation: 110),
      Author(pseudo: 'Nadia', filiere: 'GEC', level: 'BTS 2', reputation: 76),
      Author(pseudo: 'Moussa', filiere: 'ELT', level: 'BTS 1', reputation: 18),
      Author(pseudo: 'Christelle', filiere: 'IDA', level: 'BTS 2', reputation: 67),
      Author(pseudo: 'Oumar', filiere: 'RIT', level: 'BTS 2', reputation: 49),
      Author(pseudo: 'Grâce', filiere: 'FCGE', level: 'BTS 1', reputation: 12),
      Author(pseudo: 'Junior', filiere: 'SEI', level: 'BTS 1', reputation: 9),
      Author(pseudo: 'Salimata', filiere: 'GEC', level: 'BTS 1', reputation: 31),
      Author(pseudo: 'Eric', filiere: 'IDA', level: 'Licence 1', reputation: 27),
      Author(pseudo: 'Rokia', filiere: 'RIT', level: 'BTS 1', reputation: 15),
      Author(pseudo: 'Patrick', filiere: 'ELT', level: 'BTS 2', reputation: 44),
      Author(pseudo: 'Bintou', filiere: 'LOG', level: 'BTS 1', reputation: 6),
    ])
      a.pseudo: a,
  };

  final List<MockQuestion> questions = [];

  int _sequence = 1;

  /// Identifiant `x_id` (chaîne) d'un objet créé en mode simulé.
  String nextXId(String prefix) =>
      'demo$prefix${(_sequence++).toString().padLeft(5, '0')}';

  /// Votes « Utile » de [pseudos], dans l'ordre (le dernier est le plus récent).
  static Map<String, int> _likes(List<String> pseudos) =>
      {for (final p in pseudos) p: 1};

  MockComment _comment(String author, String body, Duration ago) => MockComment(
        xId: nextXId('c'),
        author: author,
        body: body,
        createdAt: DateTime.now().subtract(ago),
      );

  void _seed() {
    final now = DateTime.now();
    DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
        now.subtract(Duration(days: days, hours: hours, minutes: minutes));

    questions.addAll([
      // 1. Formule et bloc de code ; réponse validée par un professeur ;
      //    « Toi, … et 11 autres » pour Awa.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Aïcha',
        title: 'Théorème de Shannon : quelle fréquence d’échantillonnage '
            'choisir pour la voix ?',
        body: 'En TP de traitement du signal, on doit numériser un signal '
            'vocal limité à 3,4 kHz. Le cours dit qu’il faut respecter '
            r'$f_e > 2 f_{max}$, mais la téléphonie utilise 8 kHz et pas '
            '6,8 kHz. Pourquoi cette marge ?\n\n'
            'Voici mon essai de simulation :\n'
            '```python\n'
            'import numpy as np\n'
            'fmax = 3400\n'
            'fe = 2 * fmax          # 6800 Hz : est-ce suffisant ?\n'
            't = np.arange(0, 0.01, 1 / fe)\n'
            'x = np.sin(2 * np.pi * fmax * t)\n'
            '```\n'
            'Avec cette valeur, mon signal reconstruit est tout plat.',
        filiere: 'RIT',
        subject: 'Traitement du signal',
        tags: ['shannon', 'echantillonnage', 'signal'],
        createdAt: ago(hours: 5),
        viewCount: 148,
        shareCount: 6,
        votes: _likes([
          'Yao', 'Mariam', 'Ibrahim', 'Fatou', 'Serge', 'Kouadio', 'Nadia',
          'Moussa', 'Christelle', 'Junior', 'Rokia', 'Patrick', 'Oumar', 'Awa',
        ]),
        comments: [
          _comment(
            'Oumar',
            'Même question pour moi, on a le même TP jeudi.',
            const Duration(hours: 4),
          ),
          _comment(
            'Awa',
            'Regarde aussi le filtre anti-repliement, c’est lié.',
            const Duration(hours: 3, minutes: 20),
          ),
        ],
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Ibrahim',
            body: 'La condition de Shannon est une inégalité STRICTE. À '
                r'exactement $f_e = 2 f_{max}$, tu peux tomber pile sur les '
                'passages par zéro de la sinusoïde : c’est ton signal tout '
                'plat.\n\n'
                r'$$f_e > 2 \times 3400 = 6800\text{ Hz}$$'
                '\n\nEn pratique le filtre anti-repliement n’est pas '
                'parfait : il lui faut une bande de transition entre 3,4 kHz '
                'et la moitié de la fréquence d’échantillonnage. Avec 8 kHz, '
                'on garde 600 Hz de marge, d’où la norme de la téléphonie.',
            createdAt: ago(hours: 4, minutes: 10),
            teacherEndorsed: true,
            votes: _likes(['Aïcha', 'Oumar', 'Rokia', 'Yao', 'Awa']),
            thanks: {'Aïcha', 'Oumar'},
            comments: [
              _comment(
                'Aïcha',
                'Merci, avec 8000 Hz ma courbe est bien reconstruite.',
                const Duration(hours: 3),
              ),
            ],
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Awa',
            body: 'Pour le voir dans ta simulation, ajoute une phase à ta '
                'sinusoïde ou passe à 8000 Hz :\n'
                '```python\n'
                'fe = 8000\n'
                't = np.arange(0, 0.01, 1 / fe)\n'
                '```\n'
                'Tu verras tout de suite la différence sur le tracé.',
            createdAt: ago(hours: 3, minutes: 40),
            votes: _likes(['Aïcha', 'Rokia']),
            thanks: {'Aïcha'},
          ),
        ],
      ),

      // 2. Meilleure réponse acceptée.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Yao',
        title: 'Comment passer du MCD au MLD avec une association n,n ?',
        body: 'Dans mon MCD, un ÉTUDIANT peut s’inscrire à plusieurs MODULES '
            'et un MODULE reçoit plusieurs ÉTUDIANTS (cardinalités 0,n des '
            'deux côtés), avec la note portée par l’association.\n\n'
            'Au passage au MLD, où va la note et quelle est la clé primaire '
            'de la table créée ? J’ai essayé de mettre la clé du module dans '
            'la table étudiant, mais ça ne marche que pour un seul module.',
        filiere: 'IDA',
        subject: 'Bases de données',
        tags: ['merise', 'mcd', 'sql'],
        createdAt: ago(days: 1, hours: 2),
        viewCount: 231,
        shareCount: 9,
        votes: _likes(['Serge', 'Christelle', 'Eric', 'Awa', 'Mariam']),
        comments: [
          _comment(
            'Eric',
            'Classique de l’épreuve d’analyse, ça tombe presque chaque année.',
            const Duration(hours: 22),
          ),
        ],
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Christelle',
            body: 'Une association n,n devient TOUJOURS une table. Sa clé '
                'primaire est la concaténation des clés des deux entités, et '
                'les propriétés de l’association (ta note) y descendent.\n'
                '```sql\n'
                'CREATE TABLE inscription (\n'
                '  id_etudiant INT REFERENCES etudiant(id_etudiant),\n'
                '  id_module   INT REFERENCES module(id_module),\n'
                '  note        DECIMAL(4,2),\n'
                '  PRIMARY KEY (id_etudiant, id_module)\n'
                ');\n'
                '```\n'
                'Les deux colonnes sont à la fois clé primaire (ensemble) et '
                'clés étrangères (chacune).',
            createdAt: ago(days: 1),
            isAccepted: true,
            votes: _likes(['Yao', 'Serge', 'Eric', 'Awa', 'Kouadio', 'Mariam']),
            thanks: {'Yao', 'Serge', 'Awa'},
            comments: [
              _comment(
                'Yao',
                'Parfait, c’est exactement ce qui me manquait.',
                const Duration(hours: 23),
              ),
            ],
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Serge',
            body: 'Règle à retenir pour l’examen : 1,1 ou 0,1 d’un côté, la '
                'clé migre de ce côté ; n des deux côtés, on crée une table '
                'de liaison. La note dépend du couple (étudiant, module), '
                'donc elle ne peut vivre que dans cette table.',
            createdAt: ago(hours: 20),
            votes: _likes(['Yao', 'Eric']),
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Eric',
            body: 'Attention si un étudiant peut repasser le même module : '
                'ajoute la session (année) dans la clé primaire, sinon tu ne '
                'pourras enregistrer qu’une seule note par module.',
            createdAt: ago(hours: 18),
            votes: _likes(['Yao']),
          ),
        ],
      ),

      // 3. Avec photo de l'exercice.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Mariam',
        title: 'Amortissement linéaire : comment calculer la première '
            'annuité avec un prorata ?',
        body: 'Je bloque sur l’exercice en photo : un véhicule acheté '
            '12 000 000 F le 1er avril, amorti en linéaire sur 5 ans. '
            'Je trouve une annuité de 2 400 000 F pour la première année, '
            'mais le corrigé donne 1 800 000 F. Où est mon erreur ?',
        filiere: 'FCGE',
        subject: 'Comptabilité générale',
        tags: ['amortissement', 'comptabilite'],
        imageUrl: demoImage,
        createdAt: ago(days: 2, hours: 3),
        viewCount: 97,
        shareCount: 2,
        votes: _likes(['Kouadio', 'Grâce', 'Nadia']),
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Kouadio',
            body: 'Tu as oublié le prorata temporis. Le bien est mis en '
                'service le 1er avril : la première année ne compte que '
                '9 mois.\n\n'
                r'$$a_1 = 12\,000\,000 \times \frac{1}{5} \times \frac{9}{12} '
                r'= 1\,800\,000$$'
                '\n\nLes années suivantes sont à 2 400 000 F, et la dernière '
                '(la sixième) reprend les 3 mois restants : 600 000 F.',
            createdAt: ago(days: 2),
            isAccepted: true,
            teacherEndorsed: true,
            votes: _likes(['Mariam', 'Grâce', 'Nadia', 'Fatou']),
            thanks: {'Mariam', 'Grâce'},
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Grâce',
            body: 'Astuce de notre prof : compte toujours en mois de 30 jours '
                'et en année de 360 jours pour le prorata, ça évite les '
                'écarts avec le corrigé.',
            createdAt: ago(days: 1, hours: 20),
            votes: _likes(['Mariam']),
          ),
        ],
      ),

      // 4. Question d'Awa, avec des réponses : elle peut choisir la meilleure.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Awa',
        title: 'Quelle différence entre un switch de niveau 2 et un routeur ?',
        body: 'Pour le TP de réseaux, on doit relier deux salles qui ont '
            'chacune leur plage d’adresses (192.168.10.0/24 et '
            '192.168.20.0/24). Mon binôme veut mettre un simple switch entre '
            'les deux. Est-ce que ça peut marcher, et sinon pourquoi ?',
        filiere: 'RIT',
        subject: 'Réseaux',
        tags: ['reseau', 'switch', 'routage'],
        createdAt: ago(days: 3, hours: 1),
        viewCount: 176,
        shareCount: 4,
        votes: _likes(['Aïcha', 'Oumar', 'Rokia', teacherPseudo]),
        comments: [
          _comment(
            'Rokia',
            'On a eu le même piège en TP la semaine dernière.',
            const Duration(days: 2, hours: 20),
          ),
        ],
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: teacherPseudo,
            body: 'Un switch de niveau 2 commute des trames à partir des '
                'adresses MAC : il ne sort jamais du réseau IP où il se '
                'trouve. Vos deux salles sont dans deux réseaux différents, '
                'donc il faut un équipement de niveau 3 (routeur, ou switch '
                'de niveau 3) qui possède une interface dans chaque réseau '
                'et sert de passerelle : 192.168.10.1 d’un côté, '
                '192.168.20.1 de l’autre.',
            createdAt: ago(days: 2, hours: 22),
            votes: _likes(['Awa', 'Aïcha', 'Oumar', 'Rokia']),
            thanks: {'Awa'},
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Oumar',
            body: 'Pour le vérifier en TP : avec le switch seul, un ping '
                'entre les deux salles répond « réseau inaccessible ». '
                'Ajoute le routeur, configure la passerelle sur chaque '
                'poste, et le ping passe.',
            createdAt: ago(days: 2, hours: 18),
            votes: _likes(['Awa', 'Rokia']),
          ),
        ],
      ),

      // 5. Sans réponse.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Ibrahim',
        title: 'Couplage étoile ou triangle pour un moteur asynchrone '
            '230/400 V ?',
        body: 'La plaque du moteur indique 230/400 V et notre réseau est en '
            '400 V entre phases. Je ne sais jamais quel couplage choisir ni '
            'comment le justifier proprement dans la copie.',
        filiere: 'ELT',
        subject: 'Machines électriques',
        tags: ['moteur', 'couplage'],
        createdAt: ago(hours: 9),
        viewCount: 34,
        votes: _likes(['Moussa', 'Patrick']),
      ),

      // 6. Gestion commerciale.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Fatou',
        title: 'Comment calculer le seuil de rentabilité d’un point de vente ?',
        body: 'Données de l’exercice : chiffre d’affaires 40 000 000 F, '
            'charges variables 26 000 000 F, charges fixes 9 800 000 F. '
            'Je dois trouver le seuil de rentabilité et la date à laquelle '
            'il est atteint. Je ne sais pas par où commencer.',
        filiere: 'GEC',
        subject: 'Gestion commerciale',
        tags: ['seuil-de-rentabilite', 'gestion'],
        createdAt: ago(days: 4),
        viewCount: 88,
        shareCount: 1,
        votes: _likes(['Nadia', 'Salimata']),
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Nadia',
            body: 'Commence par le taux de marge sur coût variable : '
                '(40 000 000 − 26 000 000) / 40 000 000 = 35 %.\n\n'
                r'$$SR = \frac{CF}{\text{taux de MCV}} = '
                r'\frac{9\,800\,000}{0{,}35} = 28\,000\,000$$'
                '\n\nPour la date : 28 000 000 / 40 000 000 × 12 = 8,4 mois, '
                'soit vers le 12 septembre.',
            createdAt: ago(days: 3, hours: 20),
            votes: _likes(['Fatou', 'Salimata', 'Kouadio']),
            thanks: {'Fatou'},
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Salimata',
            body: 'Vérifie toujours ton résultat : au seuil, la marge sur '
                'coût variable (35 % de 28 000 000 = 9 800 000) est égale '
                'aux charges fixes, donc le résultat est nul.',
            createdAt: ago(days: 3, hours: 12),
            votes: _likes(['Fatou']),
          ),
        ],
      ),

      // 7. Java.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Serge',
        title: 'NullPointerException en Java : comment trouver la ligne '
            'fautive ?',
        body: 'Mon programme de gestion de notes plante au lancement :\n'
            '```java\n'
            'List<Double> notes = null;\n'
            'for (String ligne : lignes) {\n'
            '    notes.add(Double.parseDouble(ligne));\n'
            '}\n'
            '```\n'
            'Le message parle de NullPointerException mais je ne vois pas '
            'ce qui est nul.',
        filiere: 'IDA',
        subject: 'Programmation Java',
        tags: ['java', 'debug'],
        createdAt: ago(days: 5, hours: 4),
        viewCount: 120,
        votes: _likes(['Yao', 'Eric']),
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Yao',
            body: 'C’est ta liste : tu la déclares à null et tu appelles '
                'add() dessus. Crée-la avant la boucle :\n'
                '```java\n'
                'List<Double> notes = new ArrayList<>();\n'
                '```\n'
                'Dans la trace d’erreur, la première ligne qui cite ton '
                'fichier (at Notes.main(Notes.java:14)) donne le numéro de '
                'ligne exact.',
            createdAt: ago(days: 5),
            isAccepted: true,
            votes: _likes(['Serge', 'Eric', 'Christelle']),
            thanks: {'Serge'},
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Christelle',
            body: 'Prends l’habitude d’initialiser tes collections à la '
                'déclaration. Une liste vide se parcourt sans risque, pas '
                'une référence nulle.',
            createdAt: ago(days: 4, hours: 20),
            votes: _likes(['Serge']),
          ),
        ],
      ),

      // 8. Question d'Awa sans réponse : elle peut encore la supprimer.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Awa',
        title: 'Calcul de sous-réseaux : combien d’hôtes dans un /27 ?',
        body: 'Je révise l’adressage IP pour le BTS blanc. Pour un masque '
            r'/27, j’ai noté $2^{5} - 2 = 30$ hôtes, mais un camarade '
            'affirme que c’est 32. Qui a raison, et pourquoi retire-t-on 2 ?',
        filiere: 'RIT',
        subject: 'Réseaux',
        tags: ['adressage-ip', 'sous-reseau'],
        createdAt: ago(minutes: 35),
        viewCount: 7,
      ),

      // 9. Électrotechnique, avec formule.
      MockQuestion(
        xId: nextXId('q'),
        author: 'Moussa',
        title: 'Puissance active en triphasé : quelle tension utiliser dans '
            'la formule ?',
        body: 'Un récepteur triphasé équilibré absorbe 12 A sous 400 V avec '
            r'un facteur de puissance de 0,8. Dans $P = \sqrt{3}\, U I '
            r'\cos\varphi$, est-ce que U est la tension simple (230 V) ou '
            'composée (400 V) ?',
        filiere: 'ELT',
        subject: 'Électrotechnique',
        tags: ['triphase', 'puissance'],
        createdAt: ago(days: 6),
        viewCount: 64,
        votes: _likes(['Ibrahim', 'Patrick', 'Junior']),
        answers: [
          MockAnswer(
            xId: nextXId('a'),
            author: 'Patrick',
            body: 'U est la tension COMPOSÉE (entre phases), I le courant '
                'en ligne.\n\n'
                r'$$P = \sqrt{3} \times 400 \times 12 \times 0{,}8 '
                r'\approx 6\,651\text{ W}$$'
                '\n\nAvec la tension simple, la formule devient '
                r'$P = 3\, V I \cos\varphi$ : même résultat.',
            createdAt: ago(days: 5, hours: 20),
            votes: _likes(['Moussa', 'Ibrahim', 'Junior']),
            thanks: {'Moussa'},
          ),
          MockAnswer(
            xId: nextXId('a'),
            author: 'Ibrahim',
            body: 'Moyen mnémotechnique : racine de 3 va avec U (400 V), '
                'le 3 tout seul va avec V (230 V). Les deux écritures sont '
                'acceptées à l’examen.',
            createdAt: ago(days: 5, hours: 10),
            votes: _likes(['Moussa']),
          ),
        ],
      ),
    ]);
  }
}
