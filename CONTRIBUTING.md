# Contribuer

Dix fichiers vivent à la racine : `SKILL.md` (la méthodologie complète), `README.md` (le mode d'emploi), `REFERENTIEL.json` (la NOTICE VIVANTE — conventions mesurées des sources, épingles sha, modes de comparaison ; édition humaine seule, l'IA la lit et signale toute obsolescence), `CHANGELOG.md` (historique des versions et comptes rendus des revues), `LICENSE` (le texte juridique complet CC BY 4.0, identifié automatiquement par GitHub), `NOTICE.md` (portée du dépôt, exception tiers, attribution demandée), `CONTRIBUTING.md` (ce fichier), `.gitignore`, plus deux annexes optionnelles du protocole aero-te : `MODEL-FICHE-GENEALOGIE.md` (fiche de généalogie par dossier) et `PROCEDURE-MARCHE-ARRIERE.md` (contre-passager). `SKILL.md` reste auto-suffisant sans les annexes.

## Voies de contribution

- **Issue** : correction factuelle, source morte, pièce manquante, divergence de calcul —
  avec l'identifiant de projet concerné et la référence précise (fiche CORDIS, ligne d'export).
  Avant d'en ouvrir une, vérifier qu'elle n'existe pas déjà (Issues ouvertes et fermées) et
  alimenter le fil correspondant plutôt que dupliquer — même méthode que côté utilisateur
  (`SKILL.md`, section « Signaler un problème constaté dans ce skill »).
- **Pull request** : amélioration de la méthode, extension du gabarit, clarification d'étape.

## Règles de fond (celles du skill, valables pour ses contributeurs)

1. Jamais inventer source, date, chiffre ou citation. Absence de donnée ≠ zéro implicite.
2. Organismes publics uniquement, tels qu'ils figurent dans les sources officielles ; aucune
   personne physique nommée, même quand un contact figure sur la fiche publique.
3. Données d'entrée strictement publiques : fiches CORDIS, exports instantanés, missions de la
   plateforme Transparence Europe. Aucune donnée privée ou sensible dans une entrée comme dans
   un corps déposé.
4. Toute sortie destinée à publication passe une relecture de conformité avant envoi.
5. Vérification avant publication : le mainteneur compare obligatoirement ses copies de travail aux versions publiées retéléchargées depuis le lien brut public (octet à octet ou empreintes), avant d'y appliquer toute modification — la copie modifiée n'existe pas encore sur le lien brut tant qu'elle n'est pas poussée ; un contributeur externe décrit précisément les fichiers et sections modifiés dans sa Pull Request, et le mainteneur joue la même vérification avant intégration.
6. Limites de formulaire respectées telles qu'affichées par la plateforme au moment du dépôt.

## Licence

Contributions sous CC BY 4.0, attribution de l'auteur conservée ; les libellés d'interopérabilité
reproduits pour la plateforme et les bases CORDIS / FTS restent la propriété de leurs auteurs
respectifs (voir l'exception dans `NOTICE.md`).