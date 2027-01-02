# MODEL-FICHE-GENEALOGIE — fiche de généalogie par dossier de vérification
(annexe optionnelle du dépôt — protocole aero-te ; CC BY 4.0 comme le dépôt. `SKILL.md` reste auto-suffisant sans ce fichier.)

## Ce que c'est
Un document unique par dossier qui enchaîne les maillons horodatés de la vie du chiffre, du minerai
(l'export officiel brut) au déposant (la publication). Les pièces documentées d'une commission
d'enquête aérienne tiennent pareillement : chaque pièce porte son auteur et sa date, un tiers peut
tout refaire depuis la fiche sans l'auteur.

## Les maillons (ordre fixe, jamais de trou)

1. MINERAI — export officiel brut : nom exact du fichier, taille en octets, sha256, date+heure de
   téléchargement, nature de l'objet haché (fichier entier ou ligne extraite), URL source officielle.
2. INSTANTANÉ — copie mise en cache localement : chemin, taille en octets, sha256, date mtime.
3. FILTRE — sélection des lignes du dossier : commande nommée, pattern, nombre de lignes retenues.
4. SOMMES — recalcul ligne à ligne : script nommé, convention de séparateurs inspectée puis écrite
   PAR fichier (ex. project.csv CORDIS H2020 = point-virgule + virgule décimale ; organization.csv du
   MÊME export = point décimal pour netEcContribution, virgule pour totalCost ; FTS 2025 = virgules de milliers + point décimal — mesuré le
   31/12/2026 : la convention s'inspecte, jamais ne se présume, PAR fichier ET PAR colonne où le fichier mêle les deux décimales (mesuré le 31/12/2026 : organization.csv netEcContribution au point, totalCost à la virgule sur une même ligne — « PAR fichier » seul reste trop grossier)), résultat au centime en arithmétique décimale exacte (jamais de flottant binaire nu pour
   le centime). Comparaison canonique : valeur annoncée vs valeur recalculée depuis les lignes de la
   même source.
5. CORPS — rédaction du livrable : nombre de caractères réellement relu, verdict gradué A-E,
   confiance explicite (Élevée / Moyenne / Faible), chaque chiffre du corps pointe son maillon
   (numéro [n] renvoyant aux sources).
6. ACCUSÉ DE DÉPÔT — si et seulement si un dépôt sur plateforme a lieu : URL de l'API, code de
   réponse, horodatage, numéro de contribution rendu. Sans dépôt, la fiche s'arrête explicitement au
   maillon 5 avec l'état nommé « pas de dépôt » — ce n'est pas un trou.
7. MODÉRATION — état public, si dépôt : visible / en attente / rejeté, date du constat, commande qui
   l'a vérifié.

## Règles de la fiche
- Chaque geste porte : QUI (rôle ou pseudonyme stable — jamais un nom de personne physique) + QUAND (sondé, jamais de tête) + COMMANDE (ce
  qui a produit le maillon) + PREUVE (chemin ou empreinte).
- Chaque maillon REMPLI de la fiche doit porter le quadruple QUI+QUAND+COMMANDE+PREUVE : compléter le gabarit minimal plutôt que taire un trou ; le mtime d'un instantané reste une information technique secondaire, jamais substitut de l'heure de téléchargement du minerai ; avant toute publication, les chemins locaux sont anonymisés ({cache} plutôt que le chemin réel de la machine).
- Aucun champ de blâme : la fiche décrit des faits, pas des fautes. Un nom d'organisme apparaît comme
  MAILLON (coordinateur, partenaire, montant, date), jamais comme mis en cause.
- La marche arrière (PROCEDURE-MARCHE-ARRIERE.md) est jouable sur toute fiche complète : prendre un
  chiffre du corps publié et remonter maillon par maillon jusqu'à la borne basse de sa chaîne.
- Si un maillon casse, la chaîne a un trou : on nomme le trou, on ne « répare » pas en régénérant du
  texte.
- Maillon 1 BLOQUANT : tout chiffre qui repose sur un export brut exige au maillon 1 ses quatre attributs obligatoires (nom exact, taille en octets, sha256, date+heure de téléchargement) — à ne pas confondre avec le « quadruple » QUI+QUAND+COMMANDE+PREUVE exigé par chaque maillon rempli. Un maillon 1
  incomplètement rempli fait démarrer la généalogie sur un trou : le nommer tel quel plutôt que le
  combler a posteriori par une reconstruction.
- Cache = minerai : quand le fichier téléchargé EST la copie conservée localement (aucun second
  objet), les maillons 1 et 2 désignent le même fichier — l'écrire (« cache = minerai, pas de copie
  d'instantané distincte »), partager taille et sha256 entre les deux lignes, garder l'heure de
  téléchargement au maillon 1 et le mtime en info secondaire au maillon 2.

## Gabarit minimal (copier sous ce titre par dossier)
```
DOSSIER : {reference} — {acronyme}
   Chaque maillon porte son quadruple obligatoire :
   QUI : {rôle} | QUAND : {date et heure} | COMMANDE : {commande} | PREUVE : {référence ou empreinte}
   (les champs saillants ci-dessous complètent ce quadruple ; un champ absent se nomme « Non disponible », il ne se tait pas)
1. MINERAI    : {nom export} | {taille} o | sha256 {hash} | téléchargé {AAAA-MM-JJ HH:MM} par {rôle ou pseudonyme} | objet : {nature} | source : {URL officielle}
2. INSTANTANÉ : {chemin cache anonymisé} | {taille} o | sha256 {hash} | mtime {AAAA-MM-JJ HH:MM} (info secondaire)
3. FILTRE     : {commande} | pattern {…} | {N} lignes retenues
4. SOMMES     : {script} | convention {séparateurs PAR fichier et PAR colonne inspectés} | annoncée {X.XX €} vs recalculée {Y.YZ €} = écart {Z.ZZ €} (décimal exact)
5. CORPS      : {chemin public ou local anonymisé} | {N} caractères relus | verdict {A|B|C|D|E} confiance {Élevée|Moyenne|Faible}
6. ACCUSÉ     : {URL API} | HTTP {code} | {AAAA-MM-JJ HH:MM} | contribution {id ou Aucun}   ← si dépôt ; sinon état nommé « pas de dépôt », chaîne arrêtée au maillon 5
7. MODÉRATION : {état} | constaté {AAAA-MM-JJ} par {commande}   ← si dépôt
```

Chaque maillon rempli porte son quadruple QUI + QUAND + COMMANDE + PREUVE ; le gabarit ci-dessus en nomme les champs saillants ({rôle ou pseudonyme} = QUI, {AAAA-MM-JJ HH:MM} = QUAND, {commande}/{script} = COMMANDE, sha256/{hash}, {chemin cache anonymisé} ou {URL API} = PREUVE) — un trou se nomme (« Non disponible », « pas de dépôt »), il ne se tait pas ; la règle de remplissage complet reste celle énoncée plus haut (ligne des Règles de la fiche).

## Spécimen joué le 30/12/2026 (extrait partiel — maillons 1 et 4 ; preuve vivante de la fiche)
- Minerai FTS 2025 : export officiel public `2025_FTS_dataset_en.csv`, 81 781 874 octets,
  sha256 744489b877f16d218a57cfded3b5e0e994d4c2d16ceb6a0b5f5112abaf56ec20, téléchargé le 29/12/2026
  depuis la source officielle du Financial Transparency System ; heure de téléchargement, commande de téléchargement et rôle/pseudonyme du téléchargeur (QUI) non consignés à l'origine (mtime local du fichier : 29/12/2026 11h49 — info secondaire au rang prévu) ; empreinte revérifiée à chaque
  relance.
- Maillon 4 + borne basse : écart de 0,49 EUR du dossier FTS2025-4500104149_00010 reconstruit au
  centime entre les offsets absolus 22 791 881 (« Beneficiary's estimated contracted amount (EUR) »
  = "252,001.51") et 22 791 938 (« Commitment total amount (EUR) (A+B) » = "252,002.00"), octets hex
  relus dans PROCEDURE-MARCHE-ARRIERE.md. Script déterministe de reconstruction (aucun réseau),
  Decimal strict. Trace complète : PROCEDURE-MARCHE-ARRIERE.md.