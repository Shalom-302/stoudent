/// Constantes « produit » globales et stables de l'application.
class AppConstants {
  const AppConstants._();

  static const String appName = 'STOODENT';
  static const String appTagline = 'Le réseau d’entraide des étudiants';

  /// Adresse du site (liens partagés, pages Règles et Confidentialité, labo).
  static const String siteUrl = 'https://stoodent.kortex.sbs';
  static String questionShareUrl(String xId) => '$siteUrl/questions/$xId';
  static const String labUrl = '$siteUrl/labs';
  static const String rulesUrl = '$siteUrl/regles';
  static const String privacyUrl = '$siteUrl/confidentialite';

  /// Clés utilisées pour le stockage sécurisé (flutter_secure_storage).
  static const String accessTokenKey = 'stoudent_access_token';
  static const String refreshTokenKey = 'stoudent_refresh_token';
  static const String cachedUserKey = 'stoudent_cached_user';

  /// Nom du cookie dans lequel le backend lit le jeton de rafraîchissement
  /// (`COOKIE_REFRESH_TOKEN_KEY` de `sign/backend/core/conf.py`).
  static const String refreshCookieName = 'sign_refresh_token';

  /// Indicatif appliqué aux numéros saisis sans indicatif (Côte d'Ivoire).
  static const String defaultCountryCode = '225';

  /// Nombre de chiffres du code reçu sur WhatsApp.
  static const int otpLength = 6;

  /// Délai avant de pouvoir redemander un code, en secondes.
  static const int otpResendSeconds = 60;

  /// Règle du serveur : 10 caractères au moins, deux types de caractères.
  static const int passwordMinLength = 10;

  /// Taille de page par défaut pour les listes paginées.
  static const int defaultPageSize = 20;

  // --- Bornes des formulaires (celles du serveur) ---
  static const int questionTitleMin = 10;
  static const int questionTitleMax = 200;
  static const int postBodyMin = 20;
  static const int postBodyMax = 20000;
  static const int commentMin = 2;
  static const int commentMax = 600;
  static const int maxTags = 5;
  static const int tagMax = 40;

  // --- Filières et niveaux : suggestions, la saisie libre reste permise ---

  /// Les 33 filières officielles du BTS (codes du MESRS).
  static const List<Filiere> btsFilieres = [
    Filiere('ATPA', 'Agriculture tropicale option production animale', true),
    Filiere('ATPV', 'Agriculture tropicale option production végétale', true),
    Filiere('AACV', 'Arts et aménagement du cadre de vie', true),
    Filiere('CV', 'Communication visuelle', true),
    Filiere('COS', 'Cosmétologie', true),
    Filiere('ELT', 'Électrotechnique', true),
    Filiere('GBAT', 'Génie civil option bâtiment', true),
    Filiere('GGT', 'Génie civil option géomètre topographe', true),
    Filiere('GTP', 'Génie civil option travaux publics', true),
    Filiere('GEE', 'Génie énergétique et environnement', true),
    Filiere('GERN', 'Gestion de l’environnement et des ressources naturelles', true),
    Filiere('HST', 'Hygiène et sécurité du travail', true),
    Filiere('IACC', 'Industries agro-alimentaires et chimiques option contrôle', true),
    Filiere('IACP', 'Industries agro-alimentaires et chimiques option production', true),
    Filiere('IDA', 'Informatique développeur d’applications', true),
    Filiere('MSP', 'Maintenance des systèmes de production', true),
    Filiere('MGP', 'Mines, géologie et pétrole', true),
    Filiere('2MA', 'Moteur et mécanique automobile', true),
    Filiere('OPL', 'Optique lunetterie', true),
    Filiere('RIT', 'Réseaux informatiques et télécommunications', true),
    Filiere('SIP', 'Sécurité incendie et prévention', true),
    Filiere('SEI', 'Systèmes électroniques et informatiques', true),
    Filiere('URBA', 'Urbanisme', true),
    Filiere('AD', 'Assistanat de direction', false),
    Filiere('CJPI', 'Carrières juridiques et professions immobilières', false),
    Filiere('FA', 'Finances assurances', false),
    Filiere('FCGE', 'Finances comptabilité et gestion des entreprises', false),
    Filiere('GEC', 'Gestion commerciale', false),
    Filiere('GCT', 'Gestion des collectivités territoriales', false),
    Filiere('LOG', 'Logistique', false),
    Filiere('RHC', 'Ressources humaines et communication', false),
    Filiere('SIN', 'Sciences de l’information', false),
    Filiere('TH', 'Tourisme hôtellerie', false),
  ];

  /// Codes d'avant l'alignement sur la liste officielle.
  static const Map<String, String> legacyFilieres = {
    'FC': 'FCGE',
    'GC': 'GEC',
    'GCB': 'GBAT',
    'MMA': '2MA',
    'CJ': 'CJPI',
    'SDI': 'SIN',
  };

  static const List<String> levels = [
    'BTS 1',
    'BTS 2',
    'Licence 1',
    'Licence 2',
    'Licence 3',
    'Master 1',
    'Master 2',
    'Doctorat',
    'Cycle préparatoire',
    'Ingénieur 1',
    'Ingénieur 2',
    'Ingénieur 3',
    'Technicien supérieur',
    'Master',
    'Prépa 1re année',
    'Prépa 2e année',
  ];

  /// Code officiel d'une filière (un ancien code est converti).
  static String canonicalFiliere(String value) {
    final trimmed = value.trim();
    return legacyFilieres[trimmed.toUpperCase()] ?? trimmed;
  }

  /// « IDA » → « IDA · Informatique développeur d’applications » ; une
  /// filière hors liste (université, prépa) est renvoyée telle quelle.
  static String filiereLabel(String value) {
    final code = canonicalFiliere(value).toLowerCase();
    for (final f in btsFilieres) {
      if (f.code.toLowerCase() == code) return '${f.code} · ${f.name}';
    }
    return value;
  }

  /// Le labo virtuel est fait pour la filière RIT. Sans filière connue, on
  /// le montre plutôt que de cacher une fonctionnalité.
  static bool labIsFor(String? filiere) {
    if (filiere == null || filiere.trim().isEmpty) return true;
    return canonicalFiliere(filiere).toUpperCase() == 'RIT';
  }
}

/// Une filière du BTS : code enregistré et affiché, nom, famille.
class Filiere {
  const Filiere(this.code, this.name, this.industrial);

  final String code;
  final String name;

  /// `true` : filière industrielle ; `false` : tertiaire.
  final bool industrial;

  String get label => '$code · $name';
}
