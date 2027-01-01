# Rapport de bancs du skill — 1er janvier 2027

> Note de fraîcheur (ajoutée le 01/01 sur revue GLM-5.4) : ce rapport ATTESTE L'ÉTAT AU MOMENT
> DE SA POUSSÉE (~01h2x, v1.7.7, vingt-quatre bancs). Il est conservé tel quel — document daté,
> jamais réécrit. L'état courant vit dans CHANGELOG.md et dans tests/run-publics.sh lui-même
> (trente-huit bancs depuis B38).

Skill transparence-europe-vigilance, version 1.7.7. Batterie complète rejouée
dans la nuit du 31 décembre au 1er janvier 2027, après la série de correctifs
des audits externes. Ce rapport atteste l'état : il ne change rien au skill.

## Bancs publics (fixtures synthétiques)

Commande : `bash tests/run-publics.sh` depuis la racine du skill.

Bilan : 24 bancs sur 24 passent, code retour 0. Couverture : parité d'arrondi
(table dorée 21/21 cas), chaînage extraction puis vérification, refus nommés
(colonne absente, forme hors ensemble, montant négatif, garde Python 3.11),
comparateur (RAS, écart localisé, solos nommés, alias représentation contre
contenu), politique null et partenaire unique, titre déclaré, identifiants
stables à l'inversion, bornes des enregistrements étalés, notice gouvernante
(quatre cas), BOM lu en utf-8-sig effectif, provenance sans chemin local,
révision de la notice lue et nommée, références des hypothèses normalisées,
déclarations consommées, étiquettes de porteurs à clé entière.

## Minerai réel CORDIS H2020

Les deux fichiers CSV du jeu canonique ont été vérifiés avant tout calcul :
empreintes sha256 et tailles concordantes avec celles publiées dans
REFERENTIEL.json (project.csv 7b7fbc66…fb208d, 78 943 451 octets ;
organization.csv 76fa07e6…f15cd67, 73 102 195 octets).

Deux projets joués comme spécimens :

- UPWAVE (identifiant 691799) : extraction rc 0, vérification rc 0. La somme
  des contributions nettes retombe à 20 722 489,88 € — exactement le plafond
  écrit dans le projet, au centime. Ratio 72 %.
- MY-FI (identifiant 101000719) : extraction rc 0, vérification rc 0. Somme
  des contributions nettes 5 402 393,00 €, ratio 83 %. Valeurs identiques aux
  relevés consignés des passes précédentes du même jeu de données.

Comparateur lancé un document contre lui-même : RAS, rc 0.

## Comment rejouer

    bash tests/run-publics.sh

Pour le minerai réel, depuis la racine du skill, avec les deux CSV dans un
même dossier :

    python3 scripts/extraire_paquet.py REFERENTIEL.json <dossier> <identifiant-projet>
    python3 scripts/verifier_sortie_json.py <paquet-produit.json>

Chaque tir doit rendre code retour 0 des deux côtés.

---

Rapport produit le 1er janvier 2027 sur la v1.7.7. COMPAGNON pour Fabrice — CC BY 4.0.