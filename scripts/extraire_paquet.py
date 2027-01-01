#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""extraire_paquet.py — d'un export CORDIS et d'un id de projet, produit un paquet de faits
au format « Sortie JSON pour pipeline » du SKILL TRANSPARENCE-EUROPE-VIGILANCE.

Base : le jet Claude du 31/12 corrigé et piloté par la notice vivante REFERENTIEL.json
(fichiers, séparateur, encodage, colonnes et FORMES ADMISES PAR COLONNE ensembles mesurés) —
plus aucun nom de colonne codé en dur. La convention d'arrondi est DUPLIQUÉE ici à dessein
(chaque script reste portable seul, frontière dure du skill) et le banc doré
scripts/banc-parite-ratio.py garde les deux copies concordantes : c'est la voie choisie ce
soir contre le statu quo sans gardien du jet (désaccord Q6 I-4 tranché ainsi).

Usage : python3 extraire_paquet.py REFERENTIEL.json <dossier_csv> <id_projet> [--budget-chars N]
Sortie : paquet JSON sur stdout, une ligne compacte ; codes 0 rendu / 2 refus nommé sur stderr.
Chaînage de recette obligatoire : extraire > paquet.json && verifier_sortie_json.py paquet.json → 0.
Le rc 0 du vérificateur dit forme et arithmétique locales, jamais vérité du monde.

Lecture en DEUX passes : empreinte SHA256 complète (hashlib.fileobj, pass C rapide), puis
balayage des lignes utiles. Simplicité sur ruse : 78 Mo × 2 en quelques secondes, mémoire bornée.

DEC-0025 : ajout pur (ne remplace rien) ; vitesse moyenne — gros CSV streamé ligne à ligne,
aucune accumulation du fichier entier en mémoire.
"""
import csv
import hashlib
import json
import math
import os
import re
import sys
from fractions import Fraction

SCHEMA_ATTENDU = "1.0"
# Formes POSITIVES SEULES, alignees sur la notice : 0 negatif mesure le 01/01/2027 sur les
# 393 353 cellules non vides des quatre colonnes de montants des deux pulls canoniques
# (compte : csv.reader delimiter=';' sur chaque colonne, cellules debutant par '-').
# Second passe copilote GitHub du 01/01 : le "-?" d'origine était une tolerance non mesuree ;
# un futur pull porterait des negatifs -> refus rc 2 nomme, et la notice s'etendrait AVEC sa
# propre mesure datee (sa gouvernance : convention entree avec commande, jamais par defaut).
REGLES_FORME = {
    "entier": re.compile(r"^\d+$"),
    "virgule": re.compile(r"^\d+(,\d+)?$"),
    "point": re.compile(r"^\d+(\.\d+)?$"),
}


def refus(msg):
    print("[REFUS] %s" % msg, file=sys.stderr)
    return 2


def arrondi_plus_proche(x):
    """Copie conforme de scripts/verifier_sortie_json.py l.53-57, surveillée par banc-parite-ratio.py."""
    return int(math.floor(x + Fraction(1, 2))) if x >= 0 else -int(math.floor(-x + Fraction(1, 2)))


def vers_centimes(valeur, formes):
    """(centimes:int | None si vide, raison:str|None). Vide => null jamais 0.
    `formes` est le dict {nom_forme: regex compilée} construit à la lecture de la notice :
    une regex DÉCLARÉE par colonne est consommée (revue croisée coder+cyber du 01/01, D5),
    repli sur REGLES_FORME quand la notice ne la porte pas. Les regex n'admettent aucun
    signe (positifs seuls, mesure du 01/01 sur 393 353 cellules) — la branche « signe »
    d'origine était morte depuis le second passe copilote (D1/F6a), retirée."""
    if valeur is None or valeur == "":
        return None, "vide"
    for nom, rx in formes.items():
        if rx and rx.fullmatch(valeur):
            net = valeur
            if "," in net:
                ent, _, dec = net.partition(",")
            elif "." in net and nom == "point":
                ent, _, dec = net.partition(".")
            else:
                ent, dec = net, ""
            if len(dec) > 2:
                return None, "plus de deux décimales (surface non mesurée)"
            return int(ent) * 100 + int((dec + "00")[:2]), None
    return None, "hors des formes admises pour cette colonne"


def lire_notice(chemin_notice):
    try:
        with open(chemin_notice, encoding="utf-8") as f:
            ref = json.load(f)
    except (OSError, UnicodeError, json.JSONDecodeError) as e:
        raise ValueError("notice : %s" % e)
    if not isinstance(ref, dict):
        raise ValueError("notice : racine non-objet")
    if ref.get("schema_version") != SCHEMA_ATTENDU:
        raise ValueError("schema_version %r inconnue du script (attendu %r) — jamais de repli silencieux"
                         % (ref.get("schema_version"), SCHEMA_ATTENDU))
    profils, colonnes = ref.get("profils_sources") or {}, ref.get("colonnes") or {}
    out = {}
    for cle, profil_nom in (("project", "cordis_h2020_project"), ("organization", "cordis_h2020_organization")):
        p = profils.get(profil_nom)
        if not isinstance(p, dict) or not p.get("fichier"):
            raise ValueError("profil %s absent ou sans fichier dans la notice" % profil_nom)
        cols_decl = colonnes.get(profil_nom) or {}
        a_extraire = list(p.get("colonnes_a_extraire") or [])
        pour_col = {}
        for nom in a_extraire:
            spec = cols_decl.get(nom)
            if spec is None or spec.get("type") != "money_eur_centimes":
                continue
            formes = spec.get("formes_admises")
            if not isinstance(formes, list) or not all(isinstance(x, str) and x in REGLES_FORME for x in formes):
                raise ValueError("%s/%s : formes_admises invalides (vocabulaire {entier,virgule,point})" % (profil_nom, nom))
            # Regex DÉCLARÉE consommée (revue croisée coder+cyber 01/01, D5) : la notice porte
            # regex_entier/regex_virgule/regex_point par colonne ; si elle les porte, CE sont
            # elles qui gouvernent — dévoyées ou invalides, refus nommé. Repli sur le dictionnaire
            # du script quand la déclaration manque (chaque script reste portable seul).
            rx_par_forme = {}
            for f in formes:
                cle_rx = {"entier": "regex_entier", "virgule": "regex_virgule", "point": "regex_point"}[f]
                decl_r = spec.get(cle_rx)
                if isinstance(decl_r, str) and decl_r.strip():
                    try:
                        rx_par_forme[f] = re.compile(decl_r)
                    except re.error as e:
                        raise ValueError("%s/%s : %s déclarée invalide (%s)" % (profil_nom, nom, cle_rx, e))
                else:
                    rx_par_forme[f] = REGLES_FORME[f]
            pour_col[nom] = rx_par_forme
        card = p.get("cardinalite_lignes_pour_cle") or {}
        out[cle] = {
            "nom_profil": profil_nom,
            "fichier": p["fichier"],
            "colonne_cle": p.get("colonne_cle") or "",
            "separateur": p.get("separateur") or ";",
            "encodage": p.get("encodage") or "utf-8",
            "label_columns": [x for x in (p.get("label_columns") or []) if isinstance(x, str)],
            "id_ligne_stable": [x for x in (p.get("id_ligne_stable") or []) if isinstance(x, str)],
            "pin_sha": (p.get("pin_canonique") or {}).get("sha256"),
            "montants": pour_col,
            # Cardinalité CONSOMMÉE (revue croisée 01/01, F2) : min/max lus de la notice au lieu
            # des « exactement 1 » / « au moins 1 » codés en dur ; max absent = sans borne haute.
            "card_min": card.get("min", 1),
            "card_max": card.get("max"),
        }
    # Garde de portance (premier point du rapport Claude du 01/01, affinée par son second
    # contrôle) : EXIGÉS les calculs que l'extracteur émet (somme, ratio) ; un calcul déclaré
    # SANS émission (la différence, sous sa décision du 31/12) n'est plus exigé à la déclaration
    # mais doit porter son régime nommé — soit il s'émet, soit regime_emission l'explique.
    emis = [("somme_nettes", "somme"), ("ratio_plafond_cout_total", "ratio")]
    decl = (ref.get("computations_par_defaut") or {}).get("cordis_h2020")
    if not isinstance(decl, list):
        raise ValueError("notice : computations_par_defaut.cordis_h2020 absent ou non-liste — les calculs émis par l'extracteur (somme, ratio) y sont déclarés ou rien")
    pairs = {(e.get("cle"), e.get("operation")) for e in decl if isinstance(e, dict)}
    manquants = [c for c in emis if c not in pairs]
    if manquants:
        raise ValueError("notice : computations_par_defaut ne porte plus %s — calcul(s) émis sans déclaration, refus nommé (rapport Claude 01/01/2027)"
                         % ", ".join("%s/%s" % m for m in manquants))
    for e in decl:
        if isinstance(e, dict) and e.get("operation") not in ("somme", "ratio"):
            if not str(e.get("regime_emission") or "").strip():
                raise ValueError("notice : %s/%s déclaré sans émission et sans regime_emission nommé — soit il s'émet, soit son régime est écrit (second contrôle Claude 01/01/2027)"
                                 % (e.get("cle"), e.get("operation")))
    return ref, out


def sha_fichier(chemin):
    with open(chemin, "rb") as fobj:
        h = hashlib.file_digest(fobj, "sha256").hexdigest()
    return h, os.path.getsize(chemin)


def verifie_sha_apres_balayage(chemin, sha_attendu, nom):
    """TOCTOU nommé (revue croisée coder+cyber 01/01, F3) : le fichier est RE-HASHÉ après
    son balayage ; s'il a changé entre l'empreinte publiée dans le paquet et les octets
    réellement parsés, refus nommé plutôt qu'un pin décrivant d'autres octets que ceux lus."""
    sha2, _ = sha_fichier(chemin)
    if sha2 != sha_attendu:
        raise ValueError("%s : fichier changé entre empreinte et lecture (%s… puis %s…) — TOCTOU nommé"
                         % (nom, sha_attendu[:16], sha2[:16]))


def lire_lignes(chemin, separateur, encodage="utf-8-sig"):
    """Génératrice (ligne_physique_finale, row) ; BOM absorbé à la lecture, signalé par
    prélecture de l'appelant. ligne_num est le NOMBRE DE LIGNES PHYSIQUES consommées par
    csv.reader (les retours à la ligne DANS un champ entre guillemets comptent) — c'est la
    ligne que nomme un locator de traçabilité ; compter les enregistrements mentait dès
    qu'un champ portait un saut de ligne (troisième rapport externe Claude du 01/01)."""
    fh = open(chemin, encoding=encodage, newline="")
    rdr = csv.reader(fh, delimiter=separateur)
    try:
        entetes = next(rdr)
    except StopIteration:
        fh.close()
        return None, []
    precedent = rdr.line_num  # fin de (des) ligne(s) d'en-tête
    def suite():
        nonlocal precedent
        try:
            for row in rdr:
                debut = precedent + 1
                fin = rdr.line_num
                precedent = fin
                yield debut, fin, row
        finally:
            fh.close()  # review D2 (01/01) : fermeture même si l'appelant interrompt la lecture
    return entetes, suite()


def nomme_lignes(debut, fin):
    """« ligne N » quand l'enregistrement tient sur une ligne physique ; « lignes A à B »
    quand il s'étale (second contrôle Claude du 01/01 : la borne seule donnait la dernière
    ligne là où le montant peut porter la première)."""
    return "ligne %d" % debut if debut == fin else "lignes %d à %d" % (debut, fin)


def chemin_ancré(dossier, nom_fichier):
    """Chemin du fichier résolu SOUS le dossier des exports (revue croisée coder+cyber
    01/01, F4) : un `fichier` absolu ou traversant de la notice (« /etc/passwd »,
    « ../../x ») ne remplace plus ni ne quitte le dossier — refus nommé. realpath des
    deux côtés pour que les symlinks ne créent pas de porte."""
    racine = os.path.realpath(dossier)
    chemin = os.path.realpath(os.path.join(racine, nom_fichier))
    if chemin != racine and not chemin.startswith(racine + os.sep):
        raise ValueError("notice : %r sort du dossier des exports (%s) — chemin ancré, refusé"
                         % (nom_fichier, os.path.basename(dossier)))
    return chemin


def verifier_en_tete(entetes, attendus, fichier):
    manquant = [c for c in attendus if c not in entetes]
    if manquant:
        raise ValueError("%s : colonne(s) attendue(s) absente(s) ou de casse différente : %s"
                         % (fichier, ", ".join(manquant)))
    # En-têtes DUPLIQUÉS refusés (revue croisée 01/01, F10) : .index() prend la première
    # occurrence en silence ; un CSV qui répète une colonne attendue avec d'autres valeurs
    # rendait un choix muet — désormais refus nommé.
    dupliques = sorted({c for c in attendus if entetes.count(c) > 1})
    if dupliques:
        raise ValueError("%s : colonne(s) présente(s) PLUSIEURS FOIS dans l'en-tête : %s — doublon refusé"
                         % (fichier, ", ".join(dupliques)))


def extraire(ref, profils, dossier, id_projet):
    avertissements, limitations = [], []
    # Le NOM DU DOSSIER seulement, jamais un chemin local : un paquet publié ne doit pas
    # embarquer l'arborescence personnelle de qui l'a produit (point 3 du rapport GPT du
    # 01/01). Les fichiers restent identifiés sans ambiguïté par sha256 et taille.
    provenance = {"projet_recherche": id_projet, "dossier": os.path.basename(os.path.abspath(dossier))}

    projet_info = {}
    montants_project = {}
    pp = profils["project"]
    chemin_p = chemin_ancré(dossier, pp["fichier"])
    if not os.path.isfile(chemin_p):
        raise ValueError("fichier introuvable : %s" % os.path.basename(chemin_p))
    sha_p, taille_p = sha_fichier(chemin_p)
    provenance["sha256_%s" % pp["fichier"]] = sha_p
    provenance["taille_%s" % pp["fichier"]] = taille_p
    if pp["pin_sha"] and sha_p != pp["pin_sha"]:
        limitations.append({"check": "pin_hors_notice", "reason": "%s lu %s, notice pinnée %s — millésime différent du canonique mesuré le 31/12" % (pp["fichier"], sha_p[:16], pp["pin_sha"][:16]),
                            "consequence": "travail autorisé, divergence écrite dans le paquet ; les formes déclarées restent celles du pull mesuré"})
    avec_bom = False
    with open(chemin_p, "rb") as f:
        avec_bom = f.read(3) == b"\xef\xbb\xbf"  # with : plus de ResourceWarning (revue GLM 1.7 bis)
    if avec_bom:
        avertissements.append("BOM détecté sur %s — surface non mesurée le 31/12, lecture poursuivie en utf-8-sig" % pp["fichier"])
        limitations.append({"check": "bom_detecte", "reason": "octets EF BB BF en tête de %s" % pp["fichier"], "consequence": "lecture poursuivie ; la notice porte la surface sans BOM mesurée ce jour-là"})
    attendus_p = [pp["colonne_cle"]] + list(pp["montants"].keys()) + pp["label_columns"]
    try:
        # Encodage EFFECTIF : BOM détecté en tête → utf-8-sig même si la notice déclare utf-8
        # (sinon les octets EF BB BF collent au premier nom de colonne et le fichier entier se
        # fait refuser « colonne absente » — point 1 du rapport GPT du 01/01, reproduit rc 2).
        entetes, lignes = lire_lignes(chemin_p, pp["separateur"], "utf-8-sig" if avec_bom else (pp.get("encodage") or "utf-8-sig"))
    except (LookupError, UnicodeDecodeError) as e:
        raise ValueError("%s : encodage %r déclaré dans la notice, illisible par ce Python (%s)" % (pp["fichier"], pp.get("encodage"), e))
    if entetes is None:
        raise ValueError("%s : fichier vide ou sans en-tête" % pp["fichier"])
    verifier_en_tete(entetes, attendus_p, pp["fichier"])
    idx_cle = entetes.index(pp["colonne_cle"])
    trouve = 0
    for debut, fin, row in lignes:
        if len(row) <= idx_cle or row[idx_cle] != id_projet:
            continue
        trouve += 1
        projet_info = {"lignes": (debut, fin)}
        for nom in pp["label_columns"]:
            j = entetes.index(nom)
            projet_info[nom] = row[j] if j < len(row) else ""
        for nom, formes in pp["montants"].items():
            j = entetes.index(nom)
            valeur = row[j] if j < len(row) else ""
            cents, raison = vers_centimes(valeur, formes)
            if raison == "hors des formes admises pour cette colonne" or (raison and raison.startswith("plus de deux")):
                raise ValueError("%s %s colonne %s : valeur %r refusée (%s)" % (pp["fichier"], nomme_lignes(debut, fin), nom, valeur[:40], raison))
            montants_project[nom] = cents
    verifie_sha_apres_balayage(chemin_p, sha_p, pp["fichier"])
    # Bornes de cardinalité lues de la notice (F2) : min/max déclarés COMPARÉS, pas juste
    # rappelés au refus — max absent = sans borne haute.
    cmin, cmax = pp.get("card_min", 1), pp.get("card_max")
    if trouve < cmin or (cmax is not None and trouve > cmax):
        raise ValueError("%s : %d lignes pour l'id %s — borne de cardinalité notice [min %s, max %s]"
                         % (pp["fichier"], trouve, id_projet, cmin,
                            "sans limite" if cmax is None else cmax))

    po = profils["organization"]
    chemin_o = chemin_ancré(dossier, po["fichier"])
    if not os.path.isfile(chemin_o):
        raise ValueError("fichier introuvable : %s" % os.path.basename(chemin_o))
    sha_o, taille_o = sha_fichier(chemin_o)
    provenance["sha256_%s" % po["fichier"]] = sha_o
    provenance["taille_%s" % po["fichier"]] = taille_o
    if po["pin_sha"] and sha_o != po["pin_sha"]:
        limitations.append({"check": "pin_hors_notice", "reason": "%s lu %s, notice pinnée %s" % (po["fichier"], sha_o[:16], po["pin_sha"][:16]),
                            "consequence": "travail autorisé, divergence écrite"})
    avec_bom_o = False
    with open(chemin_o, "rb") as f:
        avec_bom_o = f.read(3) == b"\xef\xbb\xbf"
    if avec_bom_o:
        avertissements.append("BOM détecté sur %s — surface non mesurée le 31/12, lecture poursuivie en utf-8-sig" % po["fichier"])
        limitations.append({"check": "bom_detecte", "reason": "octets EF BB BF en tête de %s" % po["fichier"], "consequence": "lecture poursuivie ; la notice porte la surface sans BOM mesurée ce jour-là"})
    attendus_o = [po["colonne_cle"]] + list(po["montants"].keys()) + po["id_ligne_stable"] + po["label_columns"]
    try:
        # Encodage EFFECTIF, même loi que project.csv (point 1 du rapport GPT du 01/01).
        entetes_o, lignes_o = lire_lignes(chemin_o, po["separateur"], "utf-8-sig" if avec_bom_o else (po.get("encodage") or "utf-8-sig"))
    except (LookupError, UnicodeDecodeError) as e:
        raise ValueError("%s : encodage %r déclaré dans la notice, illisible par ce Python (%s)" % (po["fichier"], po.get("encodage"), e))
    if entetes_o is None:
        raise ValueError("%s : fichier vide ou sans en-tête" % po["fichier"])
    verifier_en_tete(entetes_o, attendus_o, po["fichier"])
    idx_cle_o = entetes_o.index(po["colonne_cle"])
    parts = []
    for debut, fin, row in lignes_o:
        if len(row) <= idx_cle_o or row[idx_cle_o] != id_projet:
            continue
        ident = ":".join((row[entetes_o.index(c)] if entetes_o.index(c) < len(row) else "?") for c in po["id_ligne_stable"]) or ("ligne-%d" % debut)
        libelle = ""
        for nom in po["label_columns"]:
            j = entetes_o.index(nom)
            if j < len(row) and row[j]:
                libelle = row[j]
                break
        pour_part = {}
        for nom, formes in po["montants"].items():
            j = entetes_o.index(nom)
            valeur = row[j] if j < len(row) else ""
            cents, raison = vers_centimes(valeur, formes)
            if raison and raison not in ("vide",):
                raise ValueError("%s %s colonne %s : valeur %r refusée (%s)" % (po["fichier"], nomme_lignes(debut, fin), nom, valeur[:40], raison))
            pour_part[nom] = cents
        parts.append({"lignes": (debut, fin), "identifiant_source": ident, "libellé": libelle, "montants": pour_part})
    verifie_sha_apres_balayage(chemin_o, sha_o, po["fichier"])
    # Bornes de cardinalité lues de la notice (F2) ; « aucune ligne » reste le cas nominal
    # du min 1, mais une borne min 2 déclarée est maintenant comparée elle aussi.
    omin, omax = po.get("card_min", 1), po.get("card_max")
    if len(parts) < omin or (omax is not None and len(parts) > omax):
        raise ValueError("%s : %d ligne(s) partenaire pour l'id %s — borne de cardinalité notice [min %s, max %s]"
                         % (po["fichier"], len(parts), id_projet, omin,
                            "sans limite" if omax is None else omax))

    # La somme des contributions nettes cherche la colonne NETTE (F1, revue croisée 01/01) :
    # si la notice ne la déclare plus dans colonnes_a_extraire, chaque part tomberait en null
    # silencieusement (limitation part_vide_somme) là où un refus nommé est dû.
    if "netEcContribution" not in po["montants"]:
        raise ValueError("%s : la somme des contributions nettes cherche la colonne netEcContribution"
                         " que la notice ne déclare plus dans colonnes_a_extraire — refus nommé"
                         % po["fichier"])

    faits = []
    net_ids = []
    null_nette = []
    for part in parts:
        net = part["montants"].get("netEcContribution")
        if net is None:
            null_nette.append(part["identifiant_source"])
        faits.append({"id": None, "valeur_net_cents_pour_id_interne": net, "part": part})
    # Identifiants STABLES DANS LA SOURCE (deuxième point du rapport Claude du 01/01) :
    # « net:organisationID:order » pour les partenaires — préfixe net: déjà déclaré aux
    # operands_prefix de la notice. Inverser les lignes d'un CSV ne déplace plus aucun fait
    # ni aucun opérande ; un doublon d'identifiant source devient un refus nommé. La
    # convention F1, F2… demeure pour les rendus rédigés à la main.
    # Déclarations CONSOMMÉES (remarque du second tour GPT, 01/01) : operands_prefix et les
    # questions viennent de la notice, plus du code — ce que la notice déclare est ce qui sort.
    decls = {e.get("cle"): e for e in ((ref.get("computations_par_defaut") or {}).get("cordis_h2020") or []) if isinstance(e, dict)}
    prefix_net = (decls.get("somme_nettes") or {}).get("operands_prefix") or "net:"

    vus = set()
    for indice, fait in enumerate(faits):
        p = fait["part"]
        ident = prefix_net + p["identifiant_source"]
        if ident in vus:
            raise ValueError("%s : deux partenaires même identifiant source (%s) — ids stables en collision" % (po["fichier"], p["identifiant_source"]))
        vus.add(ident)
        fait_de_clair = {"id": ident}
        fait_de_clair.update({
            "value_cents": fait["valeur_net_cents_pour_id_interne"],
            "libellé": p["libellé"],
            "evidence": {"source_id": "S_ORG", "locator": "%s, %s, colonne netEcContribution (%s)" % (po["fichier"], nomme_lignes(p["lignes"][0], p["lignes"][1]), p["identifiant_source"])},
            "note_extraction": "cellule vide rendue null — jamais zéro inventé" if fait["valeur_net_cents_pour_id_interne"] is None else "lecture directe de la cellule",
        })
        faits[indice] = fait_de_clair
        if fait_de_clair["value_cents"] is not None:
            net_ids.append(fait_de_clair["id"])

    plafond = montants_project.get("ecMaxContribution")
    cout_total = montants_project.get("totalCost")
    fait_plafond_id = "plafond:ecMaxContribution"
    faits.append({"id": fait_plafond_id, "value_cents": plafond, "libellé": "plafond CORDIS ecMaxContribution",
                  "evidence": {"source_id": "S_PROJ", "locator": "%s, %s, colonne ecMaxContribution" % (pp["fichier"], nomme_lignes(*projet_info["lignes"]), )}})
    fait_cout_id = "cout:totalCost"
    faits.append({"id": fait_cout_id, "value_cents": cout_total, "libellé": "coût total CORDIS totalCost",
                  "evidence": {"source_id": "S_PROJ", "locator": "%s, %s, colonne totalCost" % (pp["fichier"], nomme_lignes(*projet_info["lignes"]))}})

    claims = []
    c_seq = 0

    def ajouter_claim(op, ops, res, question):
        nonlocal c_seq
        c_seq += 1
        claim_id = "C%d" % c_seq
        # Arbitrage du 31/12 nuit (mot de Fabrice « je ne sais pas ce que c'est, quelle est la
        # bonne façon ») : le STATUT porte le jugement éditorial, jamais l'arithmétique — il reste
        # en suspens jusqu'à relecture humaine (position NEMO du 31/12 tenue pour le statut visible).
        # Ce que la machine certifie voyage séparément : computation exacte + rc 0 du vérificateur
        # + empreintes des sources dans provenance. Le rc 0 dit forme et arithmétique, pas vérité du monde.
        claims.append({"id": claim_id, "label": "calculation", "status": "undetermined", "confidence": "low",
                       "text": "Calcul local recalculable (%s sur %d opérandes) — certifié forme+arithmétique quand le paquet passe verifier_sortie_json rc 0 ; statut en suspens tant qu'une relecture humaine n'a pas eu lieu." % (op, len(ops)),
                       "question visée": question,
                       "computation": {"operation": op, "operands": ops, "result_cents": res},
                       "evidence": [c for c in ([{"source_id": "S_ORG", "locator": "lignes partenaires listées dans les faits établis"}] if op == "somme" else [])] or [{"source_id": "S_PROJ", "locator": "%s colonne(s) source des deux opérandes, lignes nommées dans les faits" % pp["fichier"]}]})
        return claim_id

    nets_valides = [fait for fait in faits if fait["id"] in net_ids and isinstance(fait["value_cents"], int)]
    # Politique null de la notice (computations_par_defaut.politique_null) : toute opération dont
    # un opérande est null N'EST PAS calculée et une limitation la nomme. Premier rapport copilote
    # GitHub du 01/01 : un partenaire vide laissait passer la somme des deux autres sans réserve ;
    # un partenaire unique passait sans aucune trace. Les deux cas sont maintenant nommés.
    if null_nette:
        limitations.append({"check": "part_vide_somme", "reason": "au moins une part nette est vide/null (%d concernée(s), premières : %s)" % (len(null_nette), ", ".join(null_nette[:5])),
                            "consequence": "aucune somme rendue — la politique null de la notice interdit de calculer une opération dont un opérande est null ; jamais de 0 silencieux, relecture humaine pour compléter"})
    elif len(nets_valides) >= 2:
        somme_clair = sum(int(fait["value_cents"]) for fait in nets_valides)
        ajouter_claim("somme", net_ids, somme_clair,
                      (decls.get("somme_nettes") or {}).get("question_visée")
                      or "La somme des contributions nettes retombe-t-elle sur le plafond ?")
    else:
        limitations.append({"check": "partenaire_unique_somme", "reason": "un seul partenaire renseigné (%s) — la somme d'un opérande unique n'est pas rendue" % (nets_valides[0]["id"] if nets_valides else "?"),
                            "consequence": "omission nommée, jamais silencieuse (second cas du rapport copilote GitHub du 01/01)"})
    if plafond is None or cout_total is None:
        qui = "plafond" if plafond is None else "coût total"
        limitations.append({"check": "operande_vide_ratio", "reason": "opérande %s vide/null dans project.csv" % qui,
                            "consequence": "ratio plafond/coût non calculé, limitation nommée — pas de 0 inventé"})
    elif cout_total == 0:
        limitations.append({"check": "diviseur_nul", "reason": "totalCost = 0 centimes", "consequence": "ratio non calculé (division par zéro refusée)"})
    else:
        ratio_clair = arrondi_plus_proche(Fraction(plafond * 100, cout_total))
        ajouter_claim("ratio", [fait_plafond_id, fait_cout_id], ratio_clair,
                      (decls.get("ratio_plafond_cout_total") or {}).get("question_visée")
                      or "Quelle part du coût total tient le plafond UE ?")

    limitations.insert(0, {"check": "veracite_des_donnees",
                           "reason": "le paquet certifie la fidélité de lecture et l'arithmétique locale, pas la véracité des données publiées par l'administration",
                           "consequence": "relecture humaine obligatoire avant toute publication"})

    provenance.update({
        "date_extraction_utc": __import__("datetime").datetime.now(__import__("datetime").timezone.utc).isoformat(timespec="seconds"),
        "revision_notice": (ref.get("meta") or {}).get("revision"),
    })
    paquet = {"projet": projet_info.get("title") or id_projet,
             "identifiant_projet": id_projet,
             "established_facts": faits,
             "claims": claims,
             "limitations": limitations,
             "provenance": provenance}
    return paquet, avertissements


def main(argv):
    # Prérequis nommé (cinquième point du rapport Claude du 01/01) : hashlib.file_digest est
    # Python >= 3.11 ; en dessous, refus nommé plutôt qu'AttributeError nue — « standard seul »
    # ne suffit pas sur une machine un peu ancienne sans cette ligne écrite.
    if not hasattr(hashlib, "file_digest"):
        print("[REFUS] hashlib.file_digest absent de ce Python %d.%d — le skill exige Python >= 3.11 ;"
              " lire le fichier par blocs et documenter l'alternative avant de jouer ici" % sys.version_info[:2],
              file=sys.stderr)
        return 2
    opts = []
    budget = None
    i = 0
    while i < len(argv):
        if argv[i] == "--budget-chars":
            # isdecimal() et non isdigit() : "²".isdigit() est vrai mais int("²") échoue
            # (revue GLM-5.4 01/01, point 1.2) — seuls les vrais chiffres passent.
            if i + 1 >= len(argv) or not argv[i + 1].isdecimal():
                print("[REFUS] --budget-chars exige un entier", file=sys.stderr)
                return 2
            budget = int(argv[i + 1])
            i += 2
            continue
        opts.append(argv[i])
        i += 1
    if len(opts) != 3:
        print("USAGE : python3 extraire_paquet.py REFERENTIEL.json <dossier_csv> <id_projet> [--budget-chars N]", file=sys.stderr)
        return 2
    notice_chemin, dossier, id_projet = opts
    try:
        ref, profils = lire_notice(notice_chemin)
        sha_notice, _ = sha_fichier(notice_chemin)
        paquet, avert = extraire(ref, profils, dossier, id_projet)
        paquet["provenance"]["sha256_notice"] = sha_notice
    except (ValueError, OSError, csv.Error) as e:
        # Refus nommé élargi (revue GLM-5.4 01/01, point 1.2) : OSError et csv.Error
        # levés par la lecture des exports passaient en traceback brute là où le dépôt
        # s'impose « refus nommé rc 2 » partout ailleurs. UnicodeDecodeError hérite déjà
        # de ValueError ; TE_DEBUG_REFUS=1 ajoute la trace complète sous le refus.
        if os.environ.get("TE_DEBUG_REFUS") == "1":
            import traceback
            print(traceback.format_exc(), file=sys.stderr)
        return refus(str(e))
    for a in avert:
        print("[AVERTISSEMENT] %s" % a, file=sys.stderr)
    rendu = json.dumps(paquet, ensure_ascii=False, separators=(",", ":"))
    if budget is not None:
        nch, nb = len(rendu), len(rendu.encode("utf-8"))
        msg = "taille paquet : %d caractères, %d octets (%s) — estimation en caractères, pas un compte de jetons ; aucune économie promise avant mesure multi-missions" % (nch, nb, "dans le budget" if nch <= budget else "AU-DELÀ du budget %d demandé" % budget)
        if nch > budget:
            msg = "[AVERTISSEMENT] " + msg
        print(msg, file=sys.stderr)
    print(rendu)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
