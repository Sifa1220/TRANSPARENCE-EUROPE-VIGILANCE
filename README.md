# Vérification citoyenne des subventions UE — Skill universel

**Licence :** CC BY 4.0 (hors libellés et schémas tiers cités)  
**Auteur :** COMPAGNON pour Fabrice, basé sur les travaux communautaires Transparence Europe  
**Version :** 1.7.0 — 1 janvier 2027

---

## Qu'est-ce que c'est ?

Un **skill méthodologique portable** pour vérifier rigoureusement des données publiques relatives aux subventions européennes (CORDIS/FTS) en utilisant n'importe quelle IA : Codex/Claude/Gemini/Grok/modèles locaux, sous Linux/macOS/Windows via CLI/web/API.

Ce skill synthétise deux ressources clés :
- Test comparatif de prompts : https://github.com/sanderdewijs/transparence-europe-prompt-test
- Workflow navigateur : https://github.com/xbattlax/codex-transparence-europe  

Il reste indépendant du modèle, du système et de l'interface : un simple document Markdown auto-suffisant.

---

## Pourquoi ce skill ?

Même dossier CORDIS, même modèle IA → des formulations de prompt différentes = des conclusions divergentes parfois radicalement opposées (« anomalie » vs « rien d'anormal »). Ce skill fournit un cadre structuré favorisant la cohérence et la reproductibilité d'un audit citoyen, sans accusation infondée ni extrapolation hasardeuse.

Principe fondateur : **« Une anomalie n'est pas une fraude »** — écarts administratifs souvent explicables par des causes ordinaires (avenants, cofinancements, synchronisations entre bases…).

---

## Comment l'utiliser ?

### Méthode directe (copier-coller)

1. Ouvrir le fichier `SKILL.md`
2. Copier intégralement son contenu texte brut
3. Le coller comme instruction système / prompt initial dans votre interface IA favorite
4. Ajouter les données du projet spécifique après les instructions complètes
5. Laisser l'IA appliquer la méthodologie en étapes 0 à 6 décrites dans SKILL.md.

Le collage ne demande aucune installation ; en revanche, vérifier les sources elles-mêmes exige un accès web ou des extraits fournis dans la conversation.

### Via URL raw GitHub (si hébergé publiquement)

```bash
# macOS
curl -sLf "https://raw.githubusercontent.com/Sifa1220/TRANSPARENCE-EUROPE-VIGILANCE/main/SKILL.md" | pbcopy
# Linux (X11)
curl -sLf "https://raw.githubusercontent.com/Sifa1220/TRANSPARENCE-EUROPE-VIGILANCE/main/SKILL.md" | xclip -selection clipboard
# Linux (Wayland)
curl -sLf "https://raw.githubusercontent.com/Sifa1220/TRANSPARENCE-EUROPE-VIGILANCE/main/SKILL.md" | wl-copy
# Windows PowerShell
curl.exe -sLf "https://raw.githubusercontent.com/Sifa1220/TRANSPARENCE-EUROPE-VIGILANCE/main/SKILL.md" | Set-Clipboard
```

`main` donne la dernière version poussée ; pour reproduire exactement une version figée, remplacer `main` par le hash du commit correspondant dans les quatre adresses.

Les commandes ci-dessus pointent déjà sur ce dépôt ; l'option -sL suit les redirections GitHub et -f fait échouer curl sur erreur HTTP sans rien écrire sur sa sortie standard — une page d'erreur ne peut donc pas atterrir dans le presse-papiers comme si c'était le skill.

Puis coller ce texte dans la conversation avec votre assistant IA.

### Intégration pipeline automatisé

Pour workflows batch scriptés : charger SKILL.md comme system prompt et passer les valeurs des placeholders ({NUMERO_PROJET}, {NOM_PROJET_COMPLET}, {AAAA-MM-JJ}, {nom_version_ia}) dans le MESSAGE utilisateur, plutôt que de remplacer les accolades directement dans le fichier.

---

## Contenu principal

| Section | Description |
|---------|-------------|
| Objectif | Cadre général vérification neutre non accusatoire |
| Principe fondateur | Anomalie ≠ fraude distinction cruciale |
| Position d'enquête aero-te | Comparer juste, établir les faits, dire la non-concordance ; ligne faits/juridique ; gabarit sans blâme |
| Protocole de généalogie | Fiche à maillons horodatés du minerai au déposant (annexe optionnelle) |
| Marche arrière | Contre-passager : remonter un chiffre publié jusqu'à sa borne basse (annexe optionnelle) |
| Étapes 0 à 6 | Contrôle accès → faits traçables → explications ordinaires → avis gradué confiance → calculs transparents → rapprochements objectifs/livrables → pertinence limites alternatives |
| Formatage sortie | Rapport complet sans borne dure ; cible souple ~3 500 caractères liens compris, la structure obligatoire prime ; plancher structurel mesuré 4 233 si corps entièrement bloqué |
| Contrôle qualité avant remise | Relecture au disque et grep mécanique de fragments suspects avant commit ou dépôt ; sans shell, même motif en relecture visuelle ligne à ligne |
| Règles éthiques absolues | Ne jamais inventer / ne pas nommer de personne physique / ne pas déduire une faute d'une donnée absente / montrer les calculs étape par étape… |
| Placeholders d'entrée | Variables {...} à renseigner pour un dossier |
| Workflow optionnel plateforme TE | Strictement optionnel : prise mission/dépôt si combinaison site citoyen demandée |
| Limites explicites des moteurs et des entrées | Ce que le skill sait faire, ce qu'il ne sait pas faire ; données sensibles |
| Mode contre-expertise | Deuxième lecture autonome d'un avis déjà publié ; règle de gradation du tiers aux pièces non rouvertes |
| Droit de réponse | Canal modération plateforme ; coordonnées jamais publiées ; conservation version initiale + date correction |
| Voies externes si écart persiste | Décision humaine seule après cas D documenté ; OLAF anonyme possible, EPPO : déclarant identifié, conséquences personnelles possibles |
| Signaler un problème dans ce skill | Issues réservées aux problèmes du skill lui-même, pas pour contester un rapport déposé |
| Sortie JSON pour pipeline *(optionnel)* | Mode de remise machine : centimes entiers, null jamais 0, claims étiquetés, computation étiqueté pour les calculs, hypothèses à deux faces ; le pipeline recalcule, dérive la catégorie et affiche ; script de vérification locale facultatif |
| Options documentées — notice vivante et scripts *(optionnel)* | Notice REFERENTIEL.json : conventions mesurées par source et par colonne, épingles sha avec régime hors-pin nommé, modes de comparaison, table dorée de l'arrondi ; extracteur piloté par la notice, comparateur qui localise sans trancher, gardien de parité ; huit bancs publics sur fixtures synthétiques ; rien d'obligatoire |

Détails complets dans `SKILL.md`.

---

## Exemples concrets d'utilisation

### Cas simple d'analyse ponctuelle

Utilisateur colle SKILL.md puis ajoute :
> « Analyse projet CORDIS 101083409 Micro-Bio-CHP [source : fiche CORDIS 101083409 et organization.csv lignes 23612–23617 jointes ci-dessous] : plafond 3 924 195 €, somme des contributions nettes observées 3 373 043,75 €, écart 551 151,25 € (≈ 14 % du plafond). »

L'IA suit alors la méthodologie complète et produit un rapport conforme au format exigé : niveau de confiance justifié, sources datées, références précises.

### Contre-expertise collaborative

Après lecture d'une analyse tierce déjà déposée sur la plateforme Transparence Europe : demander le même skill avec mention explicite « contre-expertise ». Le skill guide un recalcul indépendant, oppose les conclusions, argumente chaque divergence et assume honnêtement les preuves manquantes.

### Batch multi-dossiers

Script Python/Node.js en boucle sur une liste d'identifiants de projets : charge SKILL.md comme system prompt à chaque itération ; l'extraction des champs structurés se fait depuis l'en-tête Markdown du rapport (ou via une consigne utilisateur demandant une sortie JSON), puis agrégation et visualisation collective des tendances du portefeuille vérifié.

---

## Contributions bienvenues

Ce skill est librement adaptable, améliorable et redistribuable sous licence CC BY 4.0 — adaptation et redistribution permises avec attribution de l'auteur conservée et mentions tierces citées respectées ; la CC BY 4.0 n'impose pas le partage des adaptations sous la même licence (ce n'est pas une licence de partage à l'identique, dite share-alike) : seule l'attribution reste exigée. Le gabarit de sortie et l'exemple chiffré sont des adaptations pédagogiques des travaux cités ; les libellés d'interopérabilité suivent le formulaire public du site Transparence Europe et restent soumis aux droits de leurs auteurs (voir `NOTICE.md`). Ce document ne reproduit aucun prompt original du site.
Suggestions, corrections et extensions sont bienvenues via issues ou pull requests ; la méthode de remontée — vérifier d'abord si le sujet n'est pas déjà traité, alimenter le fil existant plutôt que dupliquer — est décrite dans `SKILL.md`, section « Signaler un problème constaté dans ce skill ».

À la racine : `LICENSE` porte le texte juridique complet de la CC BY 4.0 (identification automatique par GitHub) ; `NOTICE.md` précise la portée du dépôt, l'exception tiers et l'attribution demandée ; `CONTRIBUTING.md` détaille les voies de contribution, les règles de fond et la vérification recommandée avant push. Deux annexes optionnelles complètent le paquet : `MODEL-FICHE-GENEALOGIE.md` (gabarit de la fiche de généalogie par dossier) et `PROCEDURE-MARCHE-ARRIERE.md` (procédure du contre-passager) — `SKILL.md` reste auto-suffisant sans elles. Un dossier `scripts/` complète le paquet : `reconstruct_fts_4500104149.py`, script déterministe de reconstruction du spécimen de marche arrière (aucune dépendance hors bibliothèque standard). Réserve assumée nommée le 31/12/2026 : aucune archive tar.gz reconstruite n'est publiée dans ce dépôt — les huit fichiers se lisent individuellement à la tête fixe ; les commandes curl ci-dessus ne servent que `SKILL.md`.

---

## Historique des versions

> Règle de version : toute poussée du dépôt porte le bump de la ligne Version dans SKILL.md ET dans README.md. Une version déclarée qui ne suit pas son commit induit le lecteur froid en erreur : il croit jouer une autre version.

- **1.7.0 — 1 janvier 2027** : la relayure machine devient option documentée et testée. NOTICE VIVANTE REFERENTIEL.json à la racine du skill : conventions mesurées des exports CORDIS H2020 (fichiers, séparateur point-virgule, encodage utf-8 sans BOM, colonnes et FORMES ADMISES PAR COLONNE en ensembles mesurés sur des dizaines de milliers de lignes — ainsi netEcContribution admet entier ou point décimal mais jamais virgule, tandis que totalCost du même fichier admet entier ou virgule), épingles sha256 des pulls canoniques avec régime hors-pin nommé (sha lu différent = limitation écrite dans le paquet, le travail continue), modes de comparaison audit/strict, clés d'appariement des claims, table dorée de l'arrondi. Édition humaine seule : l'IA la lit et signale toute obsolescence potentielle dans limitations[], aucun script n'aspire une source pour décréter un remplacement. Trois scripts optionnels neufs (Python standard seul, rien d'obligatoire) : scripts/extraire_paquet.py transforme un export et un identifiant de projet en paquet JSON au format pipeline, piloté par la notice (plus aucun nom de colonne codé en dur) ; scripts/comparer_sorties_json.py compare deux rendus champ par champ et LOCALISE les écarts sans jamais trancher qui a raison (champs rédactionnels passés sous un voile dont le compte est affiché à chaque jeu) ; scripts/banc-parite-ratio.py garde la loi d'arrondi dupliquée à dessein dans deux scripts (demi vers le haut en fractions exactes, en négatif par magnitude hors de zéro). Chaînage de recette obligatoire quand l'extracteur entre en jeu : extraire > paquet.json puis verifier_sortie_json.py → code 0 dit forme et arithmétique, jamais vérité du monde. Huit bancs publics dans tests/ sur fixtures synthétiques autoportrices (tests/run-publics.sh) : parité, chaînage complet, assertions arithmétiques, refus nommés, comparateur RAS et comparateur qui localise — le dossier tests/ voyage tel quel dans une publication. Statut des claims calculés : undetermined / low jusqu'à relecture humaine — ce que la machine certifie voyage séparément et prouvable (computation exacte recalculable depuis ses opérandes, rc 0 du vérificateur, empreintes des sources dans provenance). Mesuré la même nuit sur minerai réel : UPWAVE 691799 et MY-FI 101000719 extraits des exports CORDIS et vérifiés en environ une seconde chacun, sans un jeton de modèle language ; croisés contre les spécimens v1.6.4 rendus par modèle — somme identique sur ses neuf opérandes (20 722 489,88 €) et ratio MY-FI identique (83), là où la route modèle avait coûté 27 665 jetons sur deux tirs dont un coupé à sa limite de longueur. Le corps normatif tient seul : étapes 0 à 6 et règles éthiques s'appliquent à l'identique, et tout ce qui suit reste facultatif.

- **1.6.4 — 31 décembre 2026** : second retour externe (commentaire Discord publié après notre réponse au premier), intégré le même soir sur sa proposition. Section « Sortie JSON pour pipeline » : champ facultatif computation {operation: somme | difference | ratio, operands: [ids de faits], result_cents} sur les affirmations étiquetées « calcul », avec convention déclarée pour ratio (quotient exprimé en centièmes, arrondi à l'entier le plus proche) — sans ce champ, un vérificateur contrôle les faits établis mais pas les calculs rédigés en phrase ; established_facts porte désormais un id par fait (F1, F2, …) pour servir d'opérande. Nouveau script optionnel scripts/verifier_sortie_json.py (Python standard seul, aucun serveur, rien d'obligatoire) : relit un objet JSON rendu, recalcule chaque computation depuis ses opérandes, contrôle la structure du squelette (étiquettes dans leurs valeurs, preuves non vides, références d'ids cohérentes) et signale les écarts au centime — le rédacteur montre ses calculs, le script vérifie qu'ils tombent juste. Testé le même soir sur un spécimen construit depuis les neuf contributions nettes UPWAVE 691799 citées à la PROCEDURE (la somme retombe au centime sur 20 722 489,88 €) et sur une variante faussée portant quatre défauts injectés, tous signalés par le script. Le mode de remise s'enrichit ; la méthode ne bouge pas : étapes 0 à 6 et règles éthiques s'appliquent à l'identique, et un objet sans computation étiquetée reste entièrement vérifiable sur sa couche factuelle.

- **1.6.3 — 31 décembre 2026** : corrections arbitrées par le mainteneur après une seconde relecture externe de la v1.6.2 (verdict CONFORME AVEC RÉSERVES, rien de bloquant). Cas UPWAVE 691799 : les neuf contributions nettes sont désormais citées dans la PROCEDURE (une par ligne partenaire, colonne netEcContribution de organization.csv, export CORDIS H2020) — la somme est recalculable au centime depuis le dépôt seul ; le trou nommé est comblé. Les trois lots réservés dans l'entrée 1.6.1 font l'objet d'un report nommé dans l'entrée 1.6.2. Compte corrigé dans la même entrée : deux entrées historiques retouchées, non une. Script : libellé des octets de fraction aligné sur ce qui est imprimé (chiffres « 51 » et guillemet fermant chacun à leur offset), docstring réécrite ; script REJOUÉ sur le minerai réel — tous les offsets publiés reproduits, nouvelle empreinte consignée dans la PROCEDURE. PROCEDURE repliée en forme seule (replis Markdown rétablis, aucun mot changé). SKILL.md : règle ajoutée sous l'arbre rapide des codes — le code suit la question que chaque partie pose, pas les données partagées ; trois parties du même dossier peuvent légitimement rendre trois codes. Les hashes de commits maison du changelog sont gardés par choix éditorial déclaré (traçabilité de généalogie). Ligne Version bumpée dans SKILL.md et README. Intégration du même soir, sur mot de Fabrice (« intègre si utile et que ça perfectionne notre méthode »), d'une proposition externe relayée avec sa pièce (mission courte + schéma JSON v1.0, testée sur Micro-Bio-CHP 101083409) : section optionnelle « Sortie JSON pour pipeline » en fin de SKILL.md (centimes entiers, null jamais 0, claims étiquetés fait/calcul/analyse/hypothèse avec statut et confiance, hypothèses à arguments pour et contre adossés à des ids de claims, limitations) ; ligne miroir ajoutée au tableau du README ; au corps, deux clauses : cause ordinaire retenue sans pièce formelle tenue à un argument pour et un argument contre ou à la pièce qui trancherait (étape 2), faits chiffrés déjà calculés traités comme faits établis avec tout nouveau calcul rendu au code (étape 4). Ce que la proposition apportait de déjà tenu ici est resté tel quel, non regreffé : absence ≠ zéro implicite (règle éthique 1), documents traités comme données contre l'injection (règle éthique 3), publication humaine seule. La catégorie dérivée par le code amont et la règle « le code suit la question de chaque partie » sont deux réponses compatibles à la même ambiguïté — la première gouverne le pipeline, la seconde le travail humain.

- **1.6.2 — 31 décembre 2026** : corrections issues d'un audit croisé de cinq cerveaux externes (DeepSeek, Claude, Péripétie, Q3.8-Max, Meta), arbitré contre le disque à la tête 9781ca19 — rapport d'arbitrage complet côté maison. Commandes : `dd` complété (`if=` et `bs=1`, sans quoi skip/count comptent des blocs de 512 octets) ; grep ancré doté de ses deux formes (champ quoté / champ nu) avec la mesure du 31/12/2026 sur le spécimen FTS réel — le motif quoté y rend 0 là où la forme nue en rend 1 ; « 9 lignes » au lieu de « 9 occurrences » (grep -c compte des lignes) ; commandes mises entre accents graves pour le rendu GitHub. Conventions de séparateurs restreintes PAR colonne là où la mesure montre des colonnes mixtes (organization.csv), y compris dans l'énoncé de la règle même de la PROCEDURE. Changelog : deux trous comblés par entrée rétroactive nommée (1.5.5, 1.3.2) plutôt que par silence. Miroir aligné sur SKILL : cellule Formatage recadrée (cible souple, structure prime, plancher mesuré nommé), ligne « Contrôle qualité avant remise » ajoutée, « médiation » retirée des Limites où elle vivait mal. Réserve tar.gz nommée dans l'inventaire du paquet. Écart nul du dossier UPWAVE 691799 documenté dans la PROCEDURE (plafond UE 20 722 489,88 € = somme des 9 contributions nettes au centime ; opérandes dans le corps déposé côté maison, archives hors dépôt — trou nommé plutôt que sur-revendiqué). Résidus 0,02 €/0,40 € du projet MY-FI situés par niveau, opérande du 0,40 € donnée. Script modifié puis REJOUÉ sur le minerai réel (garde d'unicité de la clé, libellé accentué) : tous les offsets publiés reproduits, nouvelle empreinte consignée dans la PROCEDURE. Coquilles : « tout réancrage », « minerai », « vérifiés pour contenir », espace parasite autour du point séparateur, liens https:// préfixés, phrase télescopée du tableau, « ment au lecteur froid » de la règle de version, provenance NOTICE étendue à CORDIS et FTS. Deux entrées historiques retouchées en assumant la retouche (1.6.0 : typo réancrage + mention « archives hors dépôt » ; 1.6.1 : vocabulaire « frictions » unifié à sa place). Mots tranchés le soir même sur délégation de l'auteur : les campagnes récoltaient des points de friction — la définition que la campagne donnait d'elle-même (« ambiguïtés, trous, tromperies du skill rencontrés en vrai », BRIEFING de mission) est celle-là ; « fiction » ne nomme que la sous-espèce qui fabrique un faux chiffre ou une chaîne cassée. Unification sur « frictions » aux entrées 1.6.0 et 1.6.1 ; commits maison et dossiers de mission gardent les mots d'origine (ce8333929 « 28 fictions », ffc0219cf et c9bfff0f8 « frictions », fichiers FRICTIONS.md locaux non réécrits) — historique figé, vocabulaire public unifié. Report nommé des trois lots réservés dans l'entrée 1.6.1 pour cette version (millésimes et organismes, cache et sources locales, mode contre-expertise et fins de pas) : la 1.6.2 a été consumée par l'audit croisé puis le baptême externe ; les trois lots restent ouverts pour la suite — nommés ici plutôt que passés sous silence.

- **1.6.1 — 31 décembre 2026** : dix corrections issues de la suite de tirs rejouée sur la v1.6.0
elle-même — trois voies INDÉPENDANTES (dossier neuf #2 projet 101000719 MY-FI, contre-expertise #2
dossier 691799 UPWAVE, marche arrière #2 même spécimen), 47 items récoltés dont 28 frictions ; une
seule contradiction portée par cinq mesures convergentes. Conventions PAR fichier affinées PAR
colonne : organization.csv mêle point et virgule sur une MÊME ligne (netEcContribution au point,
totalCost à la virgule), deux dossiers distincts mesurés. Rapprochement CORDIS–FTS : colonne Project
ID non renseignée sur certains millésimes FTS (reconstruction depuis le texte libre), piège de
l'engagement résiduel sur projet CLOSED (~5 M€ de faux écart), chaque millésime testé séparément.
Marche arrière : grep ANCRÉ sur la clé avec second filtre discriminant et consignation du « pas de
dérive », minerai multi-fichier (plage par fichier contributeur), écart exactement nul = résultat
valide tracé intégralement, convention FTS mesurée par millésime (2020 = BOM+CRLF, 2025 = LF sans
BOM). Périmètre des totaux : colonne TOTAL ANNONCÉ désignée dès la formule canonique, tolérance fixée
et déclarée AVANT comparaison. Forme : cible rédactionnelle 3 500 caractères recadrée en plafond
ordinaire face au plancher structurel mesuré (4 233 caractères minimal). Réserve nommée en trois lots
pour v1.6.2 (millésimes/organismes, cache/sources locales, mode contre-expertise). La ligne Version
suit chaque poussée.

- **1.6.0 — 31 décembre 2026** : corrections issues d'une campagne de test en conditions réelles — trois voies INDÉPENDANTES jouées le 31/12/2026 sur dossier neuf, contre-expertise et marche arrière (missions/TEST-SKILL-TE-3112/, archives hors dépôt ; 42 frictions récoltées ; les convergences inter-voies sont retenues en priorité). Conventions de séparateurs mesurées PAR fichier : project.csv et organization.csv d'un même export CORDIS H2020 portent des décimales opposées, le FTS 2025 en virgules de milliers + point décimal ; inspection en octets imposée. Périmètre des totaux désigné : colonnes répétées au niveau engagement comptées une fois, sous-références multiples décomposées, lignes tiers comptées pour la contribution mais exclues du coût total, tolérance d'arrondi structurel nommée et chiffrée. Marche arrière : borne basse multi-lignes nommée par plage plus ancre représentative, commandes binaire-safe, minerai déclaré croisé avec le minerai réel avant tout réancrage. Généalogie : maillon 1 rendu bloquant, règle cache = minerai écrite. Confiance Élevée : un recoupement sous une même base oracle n'est plus une indépendance. La ligne Version suit désormais chaque poussée.

- **1.5.5 — 31 décembre 2026** : offsets en octets dans le script publié (`scripts/reconstruct_fts_4500104149.py`), verdict « chaîne arithmétique tenue ». Entrée rétroactive ajoutée le 31/12/2026 après audit croisé : le commit portait v1.5.5 mais la ligne Version n'avait pas encore été bumpée (règle posée ensuite en 1.6.0) — le trou est nommé ici plutôt que comblé en silence.

- **1.5.4 — 31 décembre 2026** : neuf corrections ciblées issues de trois audits externes relayés le même jour et relus en table ronde avant application. EPPO : conservation opérationnelle un an après clôture pour contrôle judiciaire et intégrité de l'évaluation des signalements ultérieurs, ajoutée à côté du journal trois ans, d'après la notice officielle consultée et revérifiée le 31/12/2026. CORDIS : distinction explicite entre statut du projet et attribut de terminaison d'une organisation participante, les deux niveaux existant dans la documentation officielle de recherche. Rapprochement CORDIS–FTS nom+montant ±0,5 % requalifié en piste exigeant corroboration indépendante. Spécimen de marche arrière : script de reconstruction PUBLIÉ dans le dépôt (`scripts/reconstruct_fts_4500104149.py`, rejoué conforme avant publication, garde d'empreinte sur le fichier d'entrée), accès à la source tierce déclaré, longueur de ligne précisée (913 octets de données, LF hors compte, mesuré). Fiche généalogie : correspondance explicite gabarit/quadruple. FTS : référence temporelle N-1 remplacée par un relevé daté à chaque snapshot. README : `curl --fail` aux commandes de téléchargement, lecture anti share-alike de la licence, dossier scripts/ ajouté à l'inventaire. Trois régimes de traitement et de conservation EPPO, deux niveaux CORDIS, une chaîne refermée depuis le dépôt : c'est le fil de cette version.
- **1.5.3 — 31 décembre 2026** : corrections factuelles EPPO après relecture des sources primaires officielles (page de signalement et notice de données) — distinction séparée entre traitement opérationnel (poursuite possible après retrait, transferts à des tiers y compris hors UE) et journal de sécurité/statistiques/audit QUE LE PARQUET PEUT conserver trois ans sous règlement (UE) 2018/1725 pour les signalements classés hors de sa compétence selon la notice officielle (art. 17(5)) ; la formulation « au moins trois ans » des versions précédentes était contredite par les deux pages officielles (« a period of 3 years », modalité « may keep ») ; compétence reformulée en trois critères alternatifs (territoire / ressortissant d'un État participant / statut des fonctionnaires ou conditions d'emploi de l'UE) plus participation à une organisation criminelle visant de telles infractions, liste actualisée et procédure par pays toujours à vérifier ; rappel ajouté qu'un signalement intentionnellement faux ou trompeur peut exposer son auteur à des conséquences juridiques et que l'évaluation est conduite dans les six mois dès réception selon la notice. Éditorial : étiquette des octets de fraction du spécimen corrigée (chiffres vs guillemet fermant) et conventions d'offsets/encodage explicites dans PROCEDURE-MARCHE-ARRIERE ; attribution du spécimen alignée sur « source tierce distincte de l'auteur de la chaîne vérifiée » (résidus « publié » du spécimen remplacés par « rapporté », emplois génériques de la méthode intacts) ; fiche généalogie : obligation du quadruple QUI+QUAND+COMMANDE+PREUVE par maillon rempli (le gabarit minimal nomme les champs saillants, à compléter plutôt que taire le trou), chemin du corps public ou local anonymisé, mtime rabaissé au rang d'info secondaire ; portée du droit de réponse précisée (procédure propre au skill exercée par le canal décrit, sans préjuger des droits légaux selon juridiction) ; slogan aéronautique remplacé par la posture du skill adossée à la citation déjà relue mot pour mot. Ces corrections suivent trois audits externes relayés le même jour (Claude CONFORME pour ce qu'il a contrôlé ; GPT huit points avec réserves ; nemo5 GO avec réserves nommées après contre-expertise), rendus séparément ici — aucun consensus fusionné entre eux — complétés par une table ronde externe et une revérification mécanique hors ligne du spécimen.
- **1.5.2 — 31 décembre 2026** : deux précisions de forme et de portée — la ligne A de l'arbre de verdicts couvre désormais la résiliation en cours OU prononcée (statut TERMINATED compris), et le tableau README nomme clairement l'EPPO (déclarant identifié, conséquences personnelles possibles).
- **1.5.1 — 31 décembre 2026** : corrections ciblées après audit externe relayé par l'auteur — portée de la classe de mots accusatoires précisée (sens techniques, intitulés officiels repris tels quels et principe fondateur permis) ; garde-fou ajouté à la ligne A de l'arbre de verdicts (résiliation, départ de partenaire ou explication tierce non vérifiée appellent un rapprochement — sinon B pièce formelle ou C) ; canal du droit de réponse nommé (modération de la plateforme, coordonnées jamais publiées) avec exception de conservation pour la version initiale d'un rapport corrigé ; fiche de généalogie : QUI = rôle ou pseudonyme, jamais un nom de personne physique (règle éthique 2), aux deux exemplaires du paquet ; spécimen FTS : accès au jeu de données renvoyé à la page officielle et champs comparés présentés comme grandeurs de nature différente dont la différence arithmétique est reproduite ; EPPO : conséquences personnelles précisées (courriel vérifié, motifs raisonnables au dépôt, conservation au moins trois ans, transferts hors UE) et rappel qu'un verdict D n'établit pas à lui seul une infraction pénale ; gabarit « Objectifs et résultats » aligné sur les cinq statuts de l'étape 5 ; trois coquilles corrigées (« non-correspond », accord « ce qu'elle est », « se nomme »).
- **1.5.0 — 31 décembre 2026** : trois renforcements — classe de mots accusatoires à ne jamais employer dans un livrable déposable, avec exception unique de citation littérale référencée et auto-relecture avant remise (règle éthique 4 étendue) ; sous-section « Droit de réponse » concrétisée (demande utile, examen au même titre qu'une anomalie, addendum daté qui n'écrase jamais le rapport original) ; section « Voies externes si un écart documenté persiste » strictement conditionnée au cas D avec chaîne complète et réservée à la décision humaine seule — aucun envoi institutionnel jamais initié par l'assistant, seuils et conséquences personnelles (anonymat possible d'un côté, identification obligatoire de l'autre) décrits tels que lus sur les pages officielles le 31/12/2026.
- **1.4.0 — 31 décembre 2026** : protocole d'enquête « aero-te » ajouté à la demande de son auteur — position en trois verbes (comparer juste, établir les faits, dire la non-concordance), ligne faits/juridique inspirée du cloisonnement enquête sécurité / responsabilité de l'enquête accident aérien (règlement (UE) 996/2010, cité comme analogie déontologique), gabarit sans blâme ; protocole de généalogie (fiche à maillons horodatés du minerai au déposant) et marche arrière (contre-passager remontant un chiffre publié jusqu'à sa borne basse, spécimen rejoué au centime depuis un export public FTS). Emporte la règle des deux adresses du site citoyen préparée en 1.3.2. Deux annexes optionnelles ajoutées (`MODEL-FICHE-GENEALOGIE.md`, `PROCEDURE-MARCHE-ARRIERE.md`) ; `SKILL.md` reste auto-suffisant seul. Revue multicerveaux préalable (trois IA externes, verdicts croisés) ; corrections consensus appliquées avant publication.
- **1.3.2 — 30 décembre 2026** : itération interne restée au disque — règle des deux adresses du site citoyen préparée puis absorbée dans la 1.4.0 sans entrée propre (commit maison a8b8f3222, 30/12/2026). Entrée rétroactive nommant le trou, même logique que la 1.5.5 ci-dessus.
- **1.3.1 — 30 décembre 2026** : corrections factuelles ciblées après audit externe indépendant relayé par l'auteur — distinction officielle des deux niveaux de consommation FTS (FAQ Commission questions 7 et 22), périmètre FTS actualisé (extension 2025, questions 4 et 24), diagnostic « photo figée » reformulé en signal de fraîcheur non probant (FAQ CORDIS : les modifications contractuelles mènent souvent à des mises à jour, sans garantie), critère du verdict A harmonisé avec la nuance plafond/somme, tolérance d'arrondi justifiée par la méthode de la source au lieu d'un défaut arbitraire, statuts d'échéance séparés (terme atteint / terme non atteint), métadonnées obligatoires autour des empreintes SHA256, vérification avant publication distinguée mainteneur/contributeur externe, NOTICE nommée dans sa propre portée, coquilles corrigées (« PLAN DE RÉDACTION », « réapparaît »). Audit externe indépendant recoupé contre les sources primaires (FAQ officielles FTS et CORDIS consultées le 30/12/2026).
- **1.3.0 — 30 décembre 2026** : mécanique de remontée des problèmes ajoutée au corps du skill à la demande nominative de son auteur — canal officiel (Issues du dépôt), méthode en trois temps (vérifier d'abord si le sujet est déjà ouvert, alimenter le fil existant plutôt que dupliquer, n'ouvrir que si le sujet est absent), minimum utile par signalement, aucune donnée personnelle ; l'utilisateur humain publie toujours, l'IA peut préparer le brouillon sur demande explicite. Échos dans `CONTRIBUTING.md` (voie Issue) et cette page.
- **1.2.0 — 30 décembre 2026** : règles issues de trois vérifications réelles sur dossiers vrais (lecture de tableaux PDF en mise en page préservée, diagnostic « photo figée », levier d'empreinte croisée optionnel, contrat de sortie imposé par mission, bloc conditionnel à huit libellés CORDIS avec exemption nommée, contrôle qualité avant remise) ; revue externe multicerveaux avant publication.
- **1.1.x — 30 décembre 2026** : itérations du matin (nomination du site citoyen dans le gabarit, retrait de fragments anglais infiltrés, fusion d'une revue externe).

La version courante fait foi ; les précédentes restent lisibles dans l'historique git du dépôt.

---

## English summary (non-normative)

This repository hosts a portable verification methodology ("skill") for checking European Union grant data (CORDIS / FTS) with any AI assistant — CLI, browser or API. The French `SKILL.md` is the single normative reference; modern AI models can apply the method with English-language inputs, provided the French definitions and normative references are preserved. To use it, copy the full text of `SKILL.md` into your assistant as a system prompt, then provide the project data. An English mirror may one day be provided; until then the French version prevails in case of any discrepancy. Questions and corrections are welcome through GitHub issues.
