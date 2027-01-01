# PROCEDURE-MARCHE-ARRIERE — le contre-passager du protocole
(annexe optionnelle du dépôt — protocole aero-te ; CC BY 4.0 comme le dépôt. `SKILL.md` reste auto-suffisant sans ce fichier.)

## Principe
Prendre un chiffre quelconque dans une analyse PUBLIÉE et le remonter maillon par maillon jusqu'à la
borne basse de sa chaîne, SANS aide de l'auteur. Si la chaîne casse quelque part, la fiche a un trou.
C'est le test qui prouve que la généalogie tient — comme on teste une hypothèse d'accident en
reconstituant la pièce défaillante vie par vie. Pour une chaîne sur export brut local, la borne basse
est un offset absolu avec ses octets ; pour une fiche web ou un PDF, elle reste la source primaire
citée (étape 0).

## Les six pas
1. Partir du chiffre publié (phrase du corps déposé ou de l'avis analysé, avec son [n] de source).
2. Localiser le CORPS : nombre de caractères réellement relu, phrase retrouvée au grep -F.
3. Identifier la SOMME qui produit ce chiffre : script nommé + convention de séparateurs inspectée
   puis citée PAR fichier ET PAR colonne. Le ou LES minerais désignés par la mission ou déclarés par le
   corps sont vérifiés pour contenir la clé
   AVANT tout réancrage — grep ANCRÉ sur le champ cité, jamais la clé nue ; ancrer sur le délimiteur
   réel du champ, dans sa forme telle qu'elle figure dans l'export. Champ quoté : `grep -c '"<clé>"'
   <export>` ; champ nu (cas mesuré le 31/12/2026 sur le spécimen FTS : la clé `4500104149.00010,` y
   est nue, sans guillemets) : `grep -cE '(^|,)4500104149\.00010,' <export>`. Mesure du même jour : le
   motif quoté rendu sur cet export donne 0 là où la forme nue en donne 1 — avant de conclure « le
   corps repose sur un autre export » (règle ci-dessous), épuiser les deux formes et consigner laquelle
   a rendu. Plus un second filtre discriminant consigné dans la fiche (nom du bénéficiaire ou champ
   porteur).
Une clé courte matche des fragments tiers — mesuré le 31/12/2026 dossier UPWAVE 691799 : `grep -c '691799'`
non ancré rend 9 lignes (grep -c compte des lignes, pas des occurrences) dont AUCUNE du dossier (JAG.691799 d'un autre projet, TVA d'un
bénéficiaire). S'il ne la contient pas, le corps repose en réalité sur un autre export — le nommer,
vérifier son empreinte, réancrer dessus (cas mesuré le 31/12/2026 : corps 876190 énoncé sur FTS
2025, reposant en réalité sur CORDIS H2020/ECSEL — `grep -c 876190` dans le FTS = 0). Quand le grep
ancré TROUVE la clé, le consigner aussi (« clé présente, aucun décalage de minerai ») : l'absence
de dérive est un fait qui se note, pas un silence. Pour un minerai MULTI-FICHIER, vérifier la clé
dans CHACUN des fichiers déclarés et nommer lequel porte quoi (plafond vs somme).
4. Retracer les LIGNES qui composent la somme : offsets des champs dans la ligne source.
5. Nommer la BORNE BASSE : pour un export CSV/JSON, offset absolu des chiffres du centime dans le
   fichier minerai, contenu relu en hex ; pour une source web/PDF, référence primaire complète
   consultée. Quand la chaîne porte une SOMME sur N lignes, la borne basse est un ENSEMBLE :
   nommer la plage d'offsets du premier au dernier champ retenu PLUS une ancre représentative
   relue octet par octet — jamais un offset unique prétendant porter la somme. Une chaîne
   multi-fichiers porte UNE PLAGE PAR fichier contributeur, chacune nommée avec son propre fichier, son
   compte de lignes et ses propres bornes — un dossier peut répartir plafond et contributions sur deux
   fichiers distincts (cas mesuré le 31/12/2026, dossier 691799 : plafond dans project.csv, 9
   contributions nettes dans organization.csv). Le pas 4 nomme les offsets LIGNE PAR LIGNE dans leur
   fichier ; le pas 5 forme les ENSEMBLES et pose l'ancre — les deux pas ne se dupliquent pas. Tous les
   offsets
   SE MESURENT EN OCTETS avec un outil binaire-safe (`dd if=<export> bs=1 skip=<N> count=<n> | od -c`,
   tail -c, head -c, grep -b) : tout comptage en caractères décale la borne sur les lignes
   accentuées (décalage mesuré d'un octet, ligne OY EVERON AB du dossier 876190, 31/12/2026).
6. Conclure : la reconstruction retombe sur le chiffre publié (chaîne tenue) ou non (trou nommé).
Un écart EXACTEMENT NUL est un résultat valide à part entière : la chaîne se trace intégralement
quand même — offsets lus en octets, empreintes citées, ancre posée (cas mesuré le 31/12/2026,
dossier UPWAVE 691799 : écart 0,00 € entre plafond UE 20 722 489,88 € et Σ des 9 contributions
nettes = même valeur au centime, opérandes dans le corps déposé de la campagne contre-expertise #2
du 30/12/2026 (archives hors dépôt) ET citées ici pour rendre la somme recalculable depuis le dépôt
seul — une par ligne partenaire, colonne netEcContribution de organization.csv (export CORDIS H2020)
: 11 775 225,00 + 4 917 150,00 + 1 277 640,00 + 706 183,63 + 688 000,00 + 394 577,50 + 359 246,25 +
327 162,50 + 277 305,00 = 20 722 489,88 €, chaîne tenue jusqu'à l'offset) ; il ne se
conclut pas « rien à faire ».

Ordre de jeu recommandé quand la borne basse est un offset : commencer par le pas 5 (c'est l'ancre —
la plus dure à poser), puis vérifier les pas 4 à 1 dans l'ordre montant. Le spécimen ci-dessous joue
ainsi.

## Spécimen joué le 30/12/2026 — dossier FTS2025-4500104149_00010, écart de 0,49 EUR
Chiffre retenu : un écart de 0,49 EUR relevé sur ce dossier par une source tierce distincte de
l'auteur de la chaîne vérifiée (anomalie non expliquée, confiance élevée selon cette source). Accès
à cette source : elle n'est pas reprise ici par nom — seule sa reproduction arithmétique est testée
; ses pièces figurent uniquement dans les archives conservées hors dépôt par l'auteur, et tant
qu'elle n'est pas référencée publiquement, le chiffre de départ reste une donnée rapportée dont
SEULE la différence arithmétique est établie par cette annexe. Condition du test
remplie par construction : le chiffre ne vient pas de l'auteur de la chaîne vérifiée. La qualification
portée par cette source tierce n'est ni jugée ni reprise ici — seule sa reproduction arithmétique est testée
(mode contre-expertise du SKILL.md : pièces du tiers non rouvertes = verdict au mieux C). Périmètre :
la ligne de l'export portant cette clé, telle que ciblée par le script.

Pas 1-2 joués d'abord en tête : le chiffre retenu est l'écart 0,49 EUR tel que rapporté ; son corps
est la ligne du dossier correspondante dans l'export officiel. Pas 5 ensuite (l'ancre), puis
vérification montante, par le script déterministe de reconstruction publié dans ce dépôt — `scripts/reconstruct_fts_4500104149.py` (Python 3, bibliothèque standard seule, aucun réseau, Decimal strict ; relancé : mêmes sorties ; sha256 du script consigné plus bas après gel) :

- Minerai : export officiel public `2025_FTS_dataset_en.csv` — taille 81 781 874 octets,
  sha256 744489b877f16d218a57cfded3b5e0e994d4c2d16ceb6a0b5f5112abaf56ec20 (revérifié à chaque
  relance). Téléchargement : le millésime 2025 se télécharge depuis la page officielle du FTS citée à l'étape 0 du SKILL.md. Correspondance de clés : la clé CSV brute « 4500104149.00010, » désigne le même dossier
  que la référence publique FTS2025-4500104149_00010 (numéro de projet, point, numéro de partie — forme de la clé telle qu'elle figure dans le CSV).
  - Script publié : `scripts/reconstruct_fts_4500104149.py`, sha256
  209e57fe572667542c187f33e7daa97003002e1711bc44be33ec092587b04714 (empreintes antérieures
  a92e8f56…aacb puis 4ac4c278…3486 et b967d8b6…38df62 ; modifications : libellé des octets de
  fraction aligné sur ce qui est imprimé le 31/12/2026, puis correctifs F8/D6/D7 de la revue
  croisée coder+cyber du 01/01 — taille vérifiée AVANT toute lecture, empreinte par blocs,
  decode utf-8 explicite, ligne finissant à EOF gardée — script REJOUÉ sur le minerai réel aux
  deux reprises, tous les offsets publiés reproduits ; cette empreinte mise à jour le 01/01
  après revue GLM-5.4 qui constatait l'ancienne comme périmée) ;
  commande d'exécution : `python3 scripts/reconstruct_fts_4500104149.py <chemin-du-csv>` ; résultat
  attendu : écart 0.49 EUR et offsets cités ci-dessous ; garde intégrée : le script refuse tout
  fichier dont le sha256 diffère de 744489b877f16d218a57cfded3b5e0e994d4c2d16ceb6a0b5f5112abaf56ec20.
- Ligne cible : offset absolu début 22 791 694, longueur 913 octets de DONNÉES seules — le caractère LF de fin de ligne suit immédiatement ces 913 octets (mesuré le 31/12/2026 : premier octet suivant = LF, donc ligne complète avec terminateur = 914 octets ; toute reproduction compte les données sans le terminateur, sauf indication contraire). Le bénéficiaire de la ligne est
  identifié par la clé CSV et son offset ; son nom (champ public du jeu de données) n'est pas reproduit
  ici — citation minimale : seuls les champs qui servent la chaîne sont cités, y compris dans cette
  documentation.
- Champs source (header relu, index csv standard) :
  - col 19 « Beneficiary's estimated contracted amount (EUR) » = "252,001.51" — premier octet de la
    valeur à l'offset absolu 22 791 881 ; contenu relu b'"252,001.51"' = hex
    22 32 35 32 2c 30 30 31 2e 35 31 22 ; les chiffres de la fraction décimale « 51 » aux offsets 22 791 890 et 22 791 891 (hex 35 31) ; le guillemet fermant du champ occupe l'offset 22 791 892 (hex 22).
  - col 23 « Commitment total amount (EUR) (A+B) » = "252,002.00" — à l'offset absolu 22 791 938 ;
    contenu relu b'"252,002.00"' = hex 22 32 35 32 2c 30 30 32 2e 30 30 22.
  - col 24 « Commitment consumed amount (EUR) » = "252,001.51" (même valeur que la col 19 sur cette
    ligne).
- Convention nommée pour CE fichier après inspection d'en-tête et d'échantillon numérique (étape 1 du
  SKILL.md) : virgules = séparateurs de milliers, point = décimale — distincte de la convention CORDIS
  observée (point-virgule + virgule décimale). Le retrait des séparateurs de milliers sur ces valeurs
  laisse Decimal exact au centime.
  - Conventions d'offsets et d'empreintes (valables pour tout export binaire cité dans cette annexe) :
  index zéro-based depuis le premier octet du fichier exact téléchargé ; dans cette annexe les plages
  notées X–Y sont INCLUSIVES aux deux bornes (octet Y compris) — une tranche semi-ouverte de script
  [X, Y[ couvre donc les octets X à Y−1 inclus, soit la plage notée X–(Y−1) ; la numérotation « col N
  » affichée est 1-based (index internes des scripts décalés d'un cran) ; sha256 du fichier entier
  obligatoire, empreintes ligne/champ complémentaires jamais substitutives ; le minerai FTS 2025 cité
  plus haut est UTF-8 sans BOM à fins de ligne LF seules (mesuré sur
l'intégralité le 31/12/2026 : 0 octet CR, taille concordante avec la valeur publiée) — convention
MESURÉE PAR MILLÉSIME, jamais générique : le FTS 2020 porte un BOM (ef bb bf) et des fins de ligne
CRLF (97 653 octets CR comptés sur le fichier entier, mesuré le 31/12/2026), les exports CORDIS sont
en LF ; tout offset, toute longueur et tout comptage de lignes varient selon le fichier cité — toute longueur en octets suppose ces conventions.
- Reconstruction : 252 002,00 − 252 001,51 = 0,49 EUR — retombe exactement sur l'écart rapporté.

Verdict de la marche arrière : CHAÎNE ARITHMÉTIQUE TENUE — du chiffre public à la borne basse en octets nommés,
sans aide de l'auteur ; la provenance publique du signal initial de la source tierce n'est pas
vérifiée par cette procédure — seule la différence arithmétique entre les deux champs est établie. Les deux montants se reconstruisent au centime depuis l'export officiel ;
l'écart de 0,49 EUR est un fait arithmétique reproduit. Les deux champs comparés mesurent des
grandeurs de nature différente (montant contractuel estimé du bénéficiaire d'un côté, total
d'engagement A+B de l'autre) : ce test reproduit la DIFFÉRENCE ARITHMÉTIQUE rapportée, pas une
supposée faute administrative. Ce qu'en a conclu la source tierce relève de son jugement, pas de ce test : on identifie l'écart chiffré et ses pièces, on ne désigne personne et on ne qualifie pas la lecture d'un autre.

## Ce que le spécimen apprend à la procédure
- La borne basse d'une chaîne sur export brut est un OFFSET ABSOLU + des OCTETS RELUS EN HEX dans le
  fichier minerai ; tant qu'elle manque, le maillon des sommes reste une affirmation, pas une preuve.
- Un fichier officiel peut porter la convention INVERSE du voisin (FTS vs CORDIS) : la convention
  s'inspecte et se nomme PAR fichier, jamais héritée « du domaine ».
- Deux fichiers du MÊME export peuvent s'opposer : project.csv CORDIS H2020 à virgule décimale,
  organization.csv du même export au point décimal sur ses colonnes de contribution, à la virgule sur totalCost (mesuré le 31/12/2026, dossier 876190). La
  convention déclarée par un déposant se croise avec la convention mesurée par fichier ET PAR colonne ; une
  divergence nomme un trou de traçabilité même quand la chaîne arithmétique tient.
- La granularité descend SOUS le fichier : des colonnes d'un MÊME fichier portent parfois des conventions opposées (mesuré le 31/12/2026 sur deux dossiers distincts : organization.csv netEcContribution/ecContribution au point, totalCost à la virgule, sur une même ligne ; project.csv ecMaxContribution « 5402393 » entier contre totalCost « 6538922,78 » de la même ligne) ; l'inspection et la citation se font colonne par colonne.
- Le test marche aussi sur un chiffre produit par un tiers — c'est là qu'il est utile : il sépare ce
  qui se reproduit ou non (les chiffres) de ce qui se juge ailleurs (les qualifications).