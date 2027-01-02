# Vérification citoyenne des subventions UE — Skill universel

**Licence :** CC BY 4.0 (hors libellés et schémas tiers cités)  
**Auteur :** COMPAGNON pour Fabrice, basé sur les travaux communautaires Transparence Europe  
**Version :** 1.8.6 — 2 janvier 2027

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
| Étapes 0 à 6 | Contrôle accès → faits traçables → explications ordinaires → avis gradué confiance → calculs transparents → rapprochements objectifs/livrables/résultats → pertinence limites alternatives |
| Sélection des sources selon la nature du dossier | Onze orientations de recherche selon la question posée ; statut technique du catalogue distinct de la qualification d'accès de l'étape 0 |
| Catalogue documentaire des sources | Fiche commune de qualification aux cinq statuts nommés (IDENTIFIE … INDISPONIBLE) ; voies internationales déclarées (IATI, OCDE CRS, TOSSD, OCHA FTS, financeurs étrangers, banques multilatérales, Ukraine, TED Open Data) au statut IDENTIFIE jusqu'à sonde nominative |
| Traçabilité financière à huit niveaux | Origine → Décision → Engagement → Transfert → Réception → Utilisation → Paiement → Résultat ; complément des comparaisons des étapes 1, 4 et 5 |
| Niveaux de correspondance R-A à R-D | Échelle de rapprochement entre enregistrements distincte des verdicts A-E ; seules R-A/R-B sont des liens établis |
| Limites de la traçabilité des financements | Six états d'information ; principe directeur « Ne jamais prétendre avoir suivi l'argent plus loin que les preuves ne le permettent. » |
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
| Options documentées — notice vivante et scripts *(optionnel)* | Notice REFERENTIEL.json : conventions mesurées par source et par colonne, épingles sha avec régime hors-pin nommé, modes de comparaison, table dorée de l'arrondi ; extracteur piloté par la notice, comparateur qui localise sans trancher, gardien de parité ; quarante-quatre bancs publics sur fixtures synthétiques ; rien d'obligatoire |

Détails complets dans `SKILL.md`.

Prérequis des scripts optionnels : Python 3.11 ou plus (hashlib.file_digest) ; en dessous, l'extracteur refuse en le nommant. Les identifiants des faits établis que pose l'extracteur sont stables dans la source (net:organisationID:order pour les partenaires) — inverser les lignes d'un CSV ne déplace aucun fait ni aucun opérande.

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

## Glossaire (jargon de la maison, lu par un contributeur extérieur)

- **COMPAGNON** — l'assistant qui tient ce skill pour son auteur ; les comptes rendus le nomment comme rédacteur.
- **Protocole aero-te** — le nom interne donné au protocole de vérification décrit dans SKILL.md ; son étymologie n'est pas consignée au dépôt, c'est un nom de mission.
- **Contre-passager** — pièce d'archive qui prouve qu'un état antérieur du dépôt a bien existé et permet d'y revenir (PROCEDURE-MARCHE-ARRIERE.md).
- **Minerai / minerai réel** — les données CORDIS brutes locales contre lesquelles on rejoue les calculs (par opposition aux fixtures synthétiques des bancs).
- **Notice vivante** — REFERENTIEL.json : conventions mesurées par source et colonne, épingles sha, édition humaine seule.
- **Poussée** — publication d'un état de version sur le dépôt public (commit unique via API arbre, anti-cache monde==disque).
- **NEMO / Q6 / RACINE 4** — noms de poids ou de familles de règles internes cités dans les comptes rendus ; leur détail vit dans CHANGELOG.md et les rapports archivés.

---

## Contributions bienvenues

Ce skill est librement adaptable, améliorable et redistribuable sous licence CC BY 4.0 — adaptation et redistribution permises avec attribution de l'auteur conservée et mentions tierces citées respectées ; la CC BY 4.0 n'impose pas le partage des adaptations sous la même licence (ce n'est pas une licence de partage à l'identique, dite share-alike) : seule l'attribution reste exigée. Le gabarit de sortie et l'exemple chiffré sont des adaptations pédagogiques des travaux cités ; les libellés d'interopérabilité suivent le formulaire public du site Transparence Europe et restent soumis aux droits de leurs auteurs (voir `NOTICE.md`). Ce document ne reproduit aucun prompt original du site.
Suggestions, corrections et extensions sont bienvenues via issues ou pull requests ; la méthode de remontée — vérifier d'abord si le sujet n'est pas déjà traité, alimenter le fil existant plutôt que dupliquer — est décrite dans `SKILL.md`, section « Signaler un problème constaté dans ce skill ».

À la racine : `LICENSE` porte le texte juridique complet de la CC BY 4.0 (identification automatique par GitHub) ; `NOTICE.md` précise la portée du dépôt, l'exception tiers et l'attribution demandée ; `CONTRIBUTING.md` détaille les voies de contribution, les règles de fond et la vérification recommandée avant push. Deux annexes optionnelles complètent le paquet : `MODEL-FICHE-GENEALOGIE.md` (gabarit de la fiche de généalogie par dossier) et `PROCEDURE-MARCHE-ARRIERE.md` (procédure du contre-passager) — `SKILL.md` reste auto-suffisant sans elles. Un dossier `scripts/` complète le paquet — cinq scripts Python, dont aucun ne dépend de quoi que ce soit hors bibliothèque standard, rien n'est obligatoire :

| Script | Usage (une ligne) |
|---|---|
| `extraire_paquet.py` | D'un export CORDIS + un id de projet, produit le paquet JSON pipeline, piloté par REFERENTIEL.json (chaînage : puis `verifier_sortie_json.py`). |
| `verifier_sortie_json.py` | Relit un objet JSON rendu, recalcule chaque computation depuis ses opérandes, contrôle la structure (codes 0 RAS / 1 écart / 2 erreur). |
| `comparer_sorties_json.py` | Compare deux rendus JSON champ par champ et LOCALISE les écarts sans jamais trancher qui a raison (mode audit par défaut). |
| `banc-parite-ratio.py` | Garde de la loi d'arrondi dupliquée à dessein dans deux scripts (demi vers le haut en fractions exactes). |
| `reconstruct_fts_4500104149.py` | Reconstruction déterministe du spécimen de marche arrière (offsets en octets, empreinte consignée). |

Le dossier `tests/` voyage tel quel : fixtures synthétiques autoportrices et `run-publics.sh` (bancs publics). Réserve assumée nommée le 31/12/2026 : aucune archive tar.gz reconstruite n'est publiée dans ce dépôt — les fichiers se lisent individuellement à la tête fixe ; les commandes curl ci-dessus ne servent que `SKILL.md`.

---

## Historique des versions

L'historique complet vit dans `CHANGELOG.md` (déplacé ici sur revue GLM-5.4 du 01/01 :
soixante-treize pour cent du README était un journal de versions ; le mode d'emploi se lit
sans traverser vingt entrées de changelog). Règle inchangée : toute poussée du dépôt porte
le bump de la ligne Version dans SKILL.md ET dans README.md.

---

## English summary (non-normative)

This repository hosts a portable verification methodology ("skill") for checking European Union grant data (CORDIS / FTS) with any AI assistant — CLI, browser or API. The French `SKILL.md` is the single normative reference; modern AI models can apply the method with English-language inputs, provided the French definitions and normative references are preserved. To use it, copy the full text of `SKILL.md` into your assistant as a system prompt, then provide the project data. An English mirror may one day be provided; until then the French version prevails in case of any discrepancy. Questions and corrections are welcome through GitHub issues.
