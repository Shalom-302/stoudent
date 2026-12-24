# Contrat de STOODENT (application mobile)

Cet enfant est **mobile seulement**. Le backend et le site existent déjà dans le
dépôt `shalom-302/stoudent` (dossiers `sign/` et `client/`) et tournent sur
`https://stoodent.kortex.sbs`. L'application reproduit les écrans du site en
Flutter et parle à CETTE API, sans rien y changer. Les copies du génome
`stoudentbackend/`, `stoudentweb/` et `compose.image.yml` ont été retirées de
l'enfant : ne jamais lancer `agentsys ship` ni `agentsys deploy` ici.

Ce contrat est la transcription de l'API réelle (lue dans `sign/backend/app/client/`
et `client/services/`, `client/types/`). Il fait foi pour les chemins, champs et valeurs.

## 0. Écarts assumés par rapport aux conventions d'AgentSys

L'API de STOODENT n'est pas née du génome. Là où elle diffère, l'API gagne :

- **Identifiants** : des chaînes `x_id` (8 à 32 caractères), jamais des entiers.
  Entités : `final String xId`. Routes : `/questions/:xId`.
- **Connexion** : numéro WhatsApp (ou e-mail) + **mot de passe**. Le code WhatsApp
  ne sert qu'à vérifier le numéro à l'inscription et à réinitialiser le mot de passe.
  `features/auth/` et `core/` sont déjà adaptés par l'orchestrateur : n'y touchez pas.
- **Dates** : `created_time` est une date ISO (parser avec `core/utils/api_date.dart`).
- **Paquets ajoutés** (le SDK ne sait pas le faire) : `image_picker` (photo de
  l'exercice), `flutter_math_fork` (formules `$…$`). Rien d'autre.
- Pas de montant en FCFA, pas de GPS.
- Enveloppe identique au génome : `{code, msg, data}`, déjà retirée par Dio.
- Photos : `image_url` est un chemin `/api/v1/community/uploads/<nom>` ; l'afficher
  avec `AppEnvironment.mediaUrl(path)`.

## 1. Produit

- Promesse : le réseau d'entraide des étudiants (BTS, université, grandes écoles, prépa).
- Version mobile : communauté (questions, réponses, votes, commentaires, partage),
  Bibliothèque BTS, notifications, profil et compte.
- Hors périmètre mobile : labo virtuel 3D, Labo Terrain, avatar, progression et
  succès du labo, SignManager (administration). Le labo s'ouvre dans le navigateur
  (`https://stoodent.kortex.sbs/labs`) depuis le profil, pour la filière RIT seulement
  (ou si la filière est vide).
- L'application exige d'être connecté (le site autorise la lecture publique, pas l'app).

## 2. Rôles

Lus dans `user.roles[].name`.

| Rôle | Libellé | Peut faire |
|---|---|---|
| (aucun) / autre | Membre | tout le périmètre mobile |
| `teacher` | Professeur vérifié | en plus : « Valider (prof) » sur une réponse |
| `admin` | Administrateur | comme `teacher` (l'administration reste sur le site) |

`AuthUser.canEndorse` = `teacher` ou `admin`. `member_type` (`student`/`teacher`)
est une simple déclaration à l'inscription, sans droit.

## 3. Énumérations

| Nom | Valeurs d'API | Libellés français |
|---|---|---|
| `QuestionSort` | `recent`, `votes`, `active`, `unanswered` | Récentes, Mieux notées, Actives, Sans réponse |
| `ResourceKind` | `sujet`, `corrige`, `cours`, `td`, `autre` | Sujet, Corrigé, Cours, TD, Document (pluriels : Sujets d'examen, Corrigés, Cours, TD et exercices, Autres) |
| `ResourceSort` | `recent`, `popular`, `subject` | Récents, Populaires, Par matière |
| `ReportReason` | `spam`, `offensive`, `off_topic`, `plagiarism`, `copyright`, `broken_link`, `other` | Spam ou publicité, Propos offensants, Hors sujet, Copie sans attribution, Je suis l'auteur, retirez-le, Lien cassé, Autre |
| `PostType` | `question`, `answer` | (cible d'un vote, d'un commentaire) |
| `ReportTarget` | `question`, `answer`, `resource`, `comment` | |
| `NotificationKind` | `answer`, `accepted`, `endorsed`, `thanks`, `comment` | « a répondu à ta question », « a choisi ta réponse comme la meilleure », « un professeur a validé ta réponse », « te dit merci », « a commenté » |
| `MemberType` | `student`, `teacher` | Étudiant, Professeur |
| `ProgrammeFamily` | `industrielle`, `tertiaire` | Filières industrielles, Filières tertiaires |
| `EpreuveNature` | `écrite`, `pratique`, `orale` | Écrite, Pratique, Orale |

`ReportReason` proposées : `broken_link` et `copyright` seulement pour une ressource.

### Filières (liste de suggestions, saisie libre autorisée)

Les 33 filières BTS (code enregistré et affiché ; libellé « CODE · Nom ») :

Industrielles : ATPA Agriculture tropicale option production animale · ATPV Agriculture
tropicale option production végétale · AACV Arts et aménagement du cadre de vie · CV
Communication visuelle · COS Cosmétologie · ELT Électrotechnique · GBAT Génie civil option
bâtiment · GGT Génie civil option géomètre topographe · GTP Génie civil option travaux
publics · GEE Génie énergétique et environnement · GERN Gestion de l'environnement et des
ressources naturelles · HST Hygiène et sécurité du travail · IACC Industries
agro-alimentaires et chimiques option contrôle · IACP Industries agro-alimentaires et
chimiques option production · IDA Informatique développeur d'applications · MSP Maintenance
des systèmes de production · MGP Mines, géologie et pétrole · 2MA Moteur et mécanique
automobile · OPL Optique lunetterie · RIT Réseaux informatiques et télécommunications · SIP
Sécurité incendie et prévention · SEI Systèmes électroniques et informatiques · URBA Urbanisme.

Tertiaires : AD Assistanat de direction · CJPI Carrières juridiques et professions
immobilières · FA Finances assurances · FCGE Finances comptabilité et gestion des
entreprises · GEC Gestion commerciale · GCT Gestion des collectivités territoriales · LOG
Logistique · RHC Ressources humaines et communication · SIN Sciences de l'information · TH
Tourisme hôtellerie.

Anciens codes convertis : FC→FCGE, GC→GEC, GCB→GBAT, MMA→2MA, CJ→CJPI, SDI→SIN.

Niveaux proposés : BTS 1, BTS 2, Licence 1, Licence 2, Licence 3, Master 1, Master 2,
Doctorat, Cycle préparatoire, Ingénieur 1, Ingénieur 2, Ingénieur 3, Technicien supérieur,
Master, Prépa 1re année, Prépa 2e année.

Ces listes vivent dans `lib/core/constants/app_constants.dart` (déjà écrites :
`AppConstants.btsFilieres`, `levels`, `filiereLabel`, `labIsFor`).

## 4. Entités (réponses de l'API)

`Paged<T>` : `items`, `total`, `page`, `size`, `total_pages`.

**Author** : `pseudo` str, `filiere` str?, `level` str?, `reputation` int, `is_teacher` bool.

**AnswerPreview** : `x_id`, `excerpt`, `image_url` str?, `score` int, `is_accepted` bool,
`teacher_endorsed` bool, `thanks_count` int, `comment_count` int, `created_time`,
`author` Author, `likers` [str] (3 pseudos au plus, plus récents d'abord), `like_count` int,
`my_vote` int (-1, 0, 1), `my_thanks` bool, `is_mine` bool.
**AnswerDetail** = AnswerPreview + `body` str, `edited` bool.

**QuestionSummary** : `x_id`, `title`, `excerpt`, `filiere`, `subject` str?, `tags` [str],
`image_url` str?, `score`, `answer_count`, `view_count`, `share_count`, `comment_count`,
`has_accepted` bool, `created_time`, `author`, `likers`, `like_count`, `my_vote`, `is_mine`,
`top_answer` AnswerPreview? (la meilleure réponse, sinon la mieux notée).
**QuestionDetail** = QuestionSummary + `body`, `edited`, `answers` [AnswerDetail]
(acceptée d'abord, puis validée par un prof, puis par score).

**Comment** : `x_id`, `body`, `created_time`, `author`, `is_mine`.

**Notification** : `x_id`, `kind`, `actor` (pseudo), `question_x_id`, `question_title`,
`is_read`, `created_time`.

**Resource** : `x_id`, `title`, `url`, `domain`, `filiere`, `subject`?, `source`?,
`description`?, `kind`, `chapter`?, `session_year` int?, `original_author`?, `open_count`,
`created_time`, `author`.

**ProgrammeOverview** : `source` str, `filieres` [`code`, `name`, `family`, `documents` int,
`epreuves` int, `epreuves_covered` int].
**ProgrammeFiliere** : `source`, `code`, `name`, `family`, `coefficients` int,
`epreuves` [`name`, `nature`, `coefficient` int, `total` int, `kinds` {kind: int}],
`other` {`total`, `kinds`}.

**CommunityMeta** : `filieres` [str], `subjects` [str], `tags` [{`name`, `count`}],
`stats` {`questions`, `answers`, `members`}.

**Student** (`/students/me`) : `x_id`, `pseudo`?, `firstname`?, `lastname`?, `email`?,
`phone`?, `bio`?, `institution`?, `level`?, `filiere`?, `member_type`, `reputation` int,
`whatsapp_opt_in` bool, `total_xp`, `level_number`, `created_time`.

Texte des questions, réponses : `$…$` formule en ligne, `$$…$$` formule centrée
(LaTeX), bloc de code entre ``` ; le reste est du texte brut avec retours à la ligne.
Un widget partagé `shared/widgets/rich_body.dart` (à écrire par le constructeur
« communauté ») rend ce format ; une formule invalide s'affiche en texte brut.

Affichage des « j'aime » : « Toi, Awa et 12 autres trouvent ça utile » à partir de
`likers`, `like_count`, `my_vote` ; la liste complète s'ouvre au toucher.

Réputation (information, calculée par le serveur) : +5 par 👍 sur une question, +10 sur
une réponse, +15 meilleure réponse, +2 par Merci.

## 5. API client (`/api/v1`)

Authentification : déjà câblée (`features/auth/`), pour mémoire : `POST /auth/login`
`{identifier, password}`, `POST /auth/register`, `POST /auth/verify-otp` `{phone, code}`,
`POST /auth/resend-otp` `{phone}`, `POST /auth/forgot-password` `{phone}`,
`POST /auth/reset-password` `{phone, code, new_password}`, `POST /auth/refresh` (cookie
`sign_refresh_token`), `POST /auth/logout`, `GET /auth/me`.

### Compte (connecté) — constructeur « profil »

| Méthode | Chemin | Corps | Réponse | Règles |
|---|---|---|---|---|
| POST | `/auth/password` | `old_password`, `new_password` | `{access_token}` | Nouveau mot de passe : 10 caractères min, 2 types de caractères. Déconnecte les autres appareils ; enregistrer le nouveau jeton via `authControllerProvider.notifier.replaceAccessToken(token)`. |
| POST | `/auth/phone/start` | `password`, `phone` | `{sent}` | Envoie un code au nouveau numéro |
| POST | `/auth/phone/confirm` | `phone`, `code` | `{phone}` | Puis `authController.refreshUser()` |
| POST | `/auth/delete-account` | `password` | null | Puis `authController.logout()` |
| GET | `/students/me` | | Student | |
| PATCH | `/students/me` | `firstname`?, `lastname`? (100 max), `bio`?, `institution`? (200), `level`? (100), `filiere`? (2 à 100), `whatsapp_opt_in`? | Student | |

### Communauté — constructeur « communauté »

| Méthode | Chemin | Corps / requête | Réponse | Règles |
|---|---|---|---|---|
| GET | `/community/meta` | | CommunityMeta | |
| GET | `/community/questions` | `filiere`, `subject`, `tag`, `q` (200 max), `sort`, `page` (≥1), `size` (1 à 50, défaut 20) | Paged<QuestionSummary> | |
| POST | `/community/questions` | `title` (10 à 200), `body` (20 à 20000), `filiere` (2 à 100), `subject`? (100), `tags` [str] (5 max, 40 car. chacun), `image_url`? | `{x_id}` | |
| GET | `/community/questions/{x_id}` | | QuestionDetail | Compte une vue |
| PATCH | `/community/questions/{x_id}` | comme POST | null | Auteur seulement |
| DELETE | `/community/questions/{x_id}` | | null | Auteur, tant qu'il n'y a aucune réponse |
| POST | `/community/questions/{x_id}/answers` | `body` (20 à 20000), `image_url`? | `{x_id}` | |
| POST | `/community/questions/{x_id}/accept/{answer_x_id}` | | null | Auteur de la question ; bascule |
| POST | `/community/questions/{x_id}/share` | | `{share_count}` | À chaque appui sur Partager |
| PATCH | `/community/answers/{x_id}` | `body`, `image_url` (null pour retirer) | null | Auteur |
| DELETE | `/community/answers/{x_id}` | | null | Auteur |
| POST | `/community/answers/{x_id}/thanks` | | `{thanks_count, thanked}` | Bascule |
| POST | `/community/answers/{x_id}/endorse` | | `{teacher_endorsed}` | Rôle `teacher` ou `admin` ; bascule |
| POST | `/community/votes` | `target_type`, `target_x_id`, `value` (-1, 0, 1) | `{score, my_vote}` | 0 retire le vote ; réappuyer sur 👍 envoie 0 |
| GET | `/community/likers/{target_type}/{x_id}` | | `{total, items: [Author]}` | |
| GET | `/community/comments/{target_type}/{x_id}` | | `{items: [Comment]}` | |
| POST | `/community/comments` | `target_type`, `target_x_id`, `body` (2 à 600) | `{comment, comment_count}` | |
| DELETE | `/community/comments/{x_id}` | | `{comment_count}` | Auteur |
| POST | `/community/uploads` | multipart, champ `file` | `{image_url}` | Photo réencodée par le serveur ; délai `AppEnvironment.uploadTimeout` |
| POST | `/community/reports` | `target_type`, `target_x_id`, `reason`, `details`? (500) | `{hidden}` | |

Partage : ouvrir `https://wa.me/?text=<texte encodé>` (url_launcher) avec
« <titre> — réponds sur STOODENT : https://stoodent.kortex.sbs/questions/<x_id> », après
l'appel `/share`.

### Notifications — constructeur « profil »

| Méthode | Chemin | Corps | Réponse |
|---|---|---|---|
| GET | `/community/notifications` | | `{unread: int, items: [Notification]}` |
| POST | `/community/notifications/read` | `x_ids` [str] (vide = tout) | null |

### Bibliothèque — constructeur « profil »

| Méthode | Chemin | Requête / corps | Réponse | Règles |
|---|---|---|---|---|
| GET | `/community/library/programme` | | ProgrammeOverview | |
| GET | `/community/library/programme` | `filiere=<code>` | ProgrammeFiliere | |
| GET | `/community/resources` | `filiere`, `epreuve` (150), `other` bool, `subject`, `kind`, `year` (1990 à 2100), `q`, `sort`, `page`, `size` (≤50) | Paged<Resource> | `other=true` : documents rattachés à aucune épreuve |
| POST | `/community/resources/{x_id}/open` | | `{url, open_count}` | Puis ouvrir `url` dans le navigateur |
| POST | `/community/resources` | `title` (5 à 200), `url` (http/https), `filiere`, `subject`?, `source`? (200), `description`? (1000), `kind`, `chapter`? (150), `session_year`? , `original_author`? (150) | `{x_id, status}` | Publié après validation d'un admin : le dire à l'écran |

Signalement d'une ressource : `POST /community/reports` (route de la communauté, à
déclarer une seule fois dans `api_endpoints.dart`).

## 7. Écrans mobiles

Onglets : **Questions** · **Bibliothèque** · **Notifications** (pastille du nombre de
non lues) · **Profil**. Bouton flottant « Poser une question » sur l'onglet Questions.

### Constructeur « communauté » — `features/community/`

| Écran | Route | Données | Actions |
|---|---|---|---|
| Fil des questions (onglet) | `/home` | `meta`, `questions` paginé (défilement infini) | Recherche, filtres filière / matière / tag, tri ; par défaut la filière du membre est proposée en premier filtre mais le fil montre tout. Sur chaque carte : auteur, photo, extrait, tags, « qui a aimé », compteurs réponses · commentaires · partages · vues, meilleure réponse lisible dessous ; 👍, commenter, partager sans quitter le fil. |
| Question | `/questions/:xId` | `question`, `comments` | 👍 / 👎 question et réponses, 🙏 Merci, choisir la meilleure réponse (auteur de la question), Valider (prof), commenter question et réponses, répondre (texte + photo), modifier / supprimer sa question, sa réponse, son commentaire, signaler, partager, liste de ceux qui ont aimé. Badges « Meilleure réponse », « Validée par un professeur », « modifiée ». |
| Poser une question | `/questions/ask` | `meta` | Titre, détail, filière (préremplie avec celle du membre), matière, tags, photo (appareil ou galerie). Questions similaires proposées pendant la saisie du titre (`questions?q=<titre>&size=5`, après 400 ms). Accepte `?title=&filiere=&subject=` pour préremplir (depuis une fiche de la bibliothèque). |
| Modifier la question | `/questions/:xId/edit` | `question` | Même formulaire |

### Constructeur « profil » — `features/library/`, `features/notifications/`, `features/profile/`

| Écran | Route | Données | Actions |
|---|---|---|---|
| Bibliothèque (onglet) | (onglet) | `programme` | Filières groupées par famille, celle du membre en premier ; couverture « 8/10 épreuves avec des documents » ; nombre de documents. Encadré « Droits d'auteur : STOODENT ne copie aucun document, chaque fiche ouvre la page de son hébergeur ». Bouton « Proposer un document ». |
| Filière | `/library/:code` | `programme?filiere=` | Épreuves officielles : nature, coefficient, nombre de documents par type ; épreuve vide → invite à proposer un document ; ligne « Autres documents ». |
| Documents | `/library/:code/documents?epreuve=…` ou `?other=1` | `resources` paginé | Filtres type, année, recherche, tri. Fiche : titre, type, année, source, auteur d'origine, hébergeur (`domain`), nombre d'ouvertures. Actions : Ouvrir (appel `/open` puis navigateur), Poser une question (vers `/questions/ask` prérempli), Signaler. |
| Proposer un document | `/library/propose` | | Formulaire (voir bornes), message « visible après validation ». |
| Notifications (onglet) | (onglet) | `notifications` | Ouvrir l'onglet marque tout comme lu ; toucher une ligne ouvre la question. Tirer pour rafraîchir. |
| Profil (onglet) | (onglet) | `students/me` | Pseudo, filière, niveau, établissement, réputation, type de membre. Liens : Modifier mon profil, Compte, Labo virtuel (RIT), Règles (`/regles`) et Confidentialité (`/confidentialite`) du site dans le navigateur, Se déconnecter. |
| Modifier mon profil | `/profile/edit` | `students/me` | Prénom, nom, bio, établissement, niveau, filière, « Recevoir les infos STOODENT sur WhatsApp » (décoché par défaut, révocable). |
| Compte | `/profile/account` | | Changer le mot de passe, changer de numéro (mot de passe + nouveau numéro, puis code), supprimer mon compte (mot de passe, confirmation explicite). |

Le compteur de non lues de l'onglet vient d'un fournisseur de `features/notifications/`
que `navigation_container.dart` observe.

## 9. Jeu de démonstration (`shared/mock/mock_store.dart`)

Comptes de démonstration (déjà dans la datasource mock de l'authentification, mot de
passe `Stoodent2026`) : `2250700000001` Awa (étudiante, RIT, BTS 2),
`2250700000002` Prof. Koné (rôle `teacher`).

Données à créer, cohérentes entre elles :

- 8 questions au moins, sur IDA, RIT, FCGE, GEC et ELT, dont : une avec photo (image
  d'asset locale ou sans réseau : prévoir un repli), une sans réponse, une avec meilleure
  réponse acceptée, une avec réponse validée par un professeur, une contenant une formule
  `$…$` et un bloc de code, une dont Awa est l'auteur.
- 2 à 3 réponses par question répondue, des commentaires, des « j'aime » nommés.
- Bibliothèque : les 33 filières (codes ci-dessus) avec couverture ; pour RIT, IDA et
  FCGE, 5 épreuves chacune avec nature et coefficient et 12 documents au moins répartis
  sur les types ; liens vers `https://www.fomesoutra.com/…`.
- 6 notifications, dont 2 non lues, une de chaque type.
- Toutes les actions modifient le magasin en mémoire (vote, merci, commentaire, question
  posée, réponse, lecture des notifications, profil modifié), pour que l'APK de
  démonstration déroule tout le parcours hors ligne.

## 10. Partage des fichiers communs entre constructeurs

- `core/constants/api_endpoints.dart` et `core/routing/app_routes.dart` : **déjà écrits**
  par l'orchestrateur à partir de ce contrat. Ne pas les réécrire ; n'y ajouter qu'un
  chemin manquant, par une modification ciblée.
- `core/routing/app_router.dart`, `features/navigation/navigation_container.dart`,
  `shared/mock/mock_store.dart` : chaque constructeur y ajoute SES lignes par des
  modifications ciblées (jamais de réécriture du fichier entier : l'autre constructeur
  y travaille en même temps). Dans `mock_store.dart`, chacun range ses données dans un
  fichier à part (`shared/mock/mock_community.dart`, `shared/mock/mock_library.dart`,
  `shared/mock/mock_profile.dart`) et n'ajoute au magasin que les champs qui y renvoient.
- `shared/widgets/rich_body.dart` et `shared/widgets/author_line.dart` : constructeur
  « communauté ».
