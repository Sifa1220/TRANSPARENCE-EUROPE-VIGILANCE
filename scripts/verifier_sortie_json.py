#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vérification facultative d'un objet JSON rendu au format « Sortie JSON pour pipeline ».

Le SKILL TRANSPARENCE-EUROPE-VIGILANCE reste auto-suffisant sans ce script : c'est un
vérificateur LOCAL ET FACULTATIF (Python standard seul, aucun serveur, rien d'obligatoire).
Il relit un objet JSON rendu par l'IA, recalcule ce qui est vérifiable et signale les écarts.
Le rédacteur montre toujours ses calculs ; ce script vérifie qu'ils tombent juste.

Usage  : python3 verifier_sortie_json.py <fichier.json>
Sortie : 0 = aucun écart signalé ; 1 = au moins un écart ou défaut ; 2 = erreur d'usage,
de lecture ou de structure (type inattendu, v1.8.5).

Ce que le script vérifie :
  - structure : established_facts[] présent et formé ; claims[] formé quand il porte des
    affirmations — absent ou liste vide, c'est l'état « zéro parole » déclaré par la notice
    extracteur (v1.7.11), nommé dans le bilan et non un écart ; tout autre type non-liste
    est un défaut nommé (typage strict, rapport copilote 02/01/2027) ; ids uniques ;
    label / status / confidence dans leurs valeurs ; evidence des claims non vide — objet
    unique {source_id, locator} ou liste de tels objets, les deux formes étant admises ;
    tout champ *_cents entier ou null (jamais chaîne ni booléen) — le scan global
    est le SEUL propriétaire de ce contrôle de typage, les boucles ne le dupliquent pas ;
    hypotheses[] pointant sur des claim_id existants, arguments_for / arguments_against
    sur des ids de claims existants ; limitations[] formée quand elle est là ; pour ces deux
    champs, un type présent non-liste est un défaut nommé — plus jamais ignoré en silence
    (typage strict, rapport copilote du 02/01/2027).
  - arithmétique : chaque claim portant computation {operation, operands, result_cents}
    est recalculé depuis ses opérandes (ids de faits établis) — somme exacte, difference
    exacte (operands [a, b] = a − b), ratio en centièmes arrondi à l'entier le plus
    proche (convention déclarée dans la section JSON du SKILL), calculé en fractions
    exactes — aucun flottant entre la convention et le résultat.

Ce que le script ne vérifie PAS : si les faits établis sont vrais — leurs sources restent
l'affaire du rédacteur et de la relecture humaine — ni les catégories dérivées. Il contrôle
l'arithmétique et la cohérence de forme, jamais le monde.

Ajout pur (DEC-0025) : remplace rien, naît de la seconde proposition externe du 31/12/2026.
Retouches du même soir après revue gemini-agy (verdict CONFORME AVEC RÉSERVES, echange/
revue-te-v164-3112/) : D1 result_cents null rendu en écart propre au lieu d'un plantage,
D2 ratio passé aux fractions exactes, D3 double-signalement des champs *_cents retiré.
Retouche du 02/01/2027 (premier retour Claude relayé par Fabrice sur la tête v1.8.4, tri
E-tri-claude-v184-0201.md, reproduction E-repro-claude-v184.log avant correctif) : filet
global try/except TypeError en refus nommé rc 2 (convention B38 élargie) + bilan comptant
les claims « calculation » sans bloc computation (« N calcul(s) non vérifié(s) », rc
inchangé — computation est documenté facultatif). Second retour du même jour
(RETOUR-CLAUDE2-V185-0201.txt, tri E-tri-claude2-v185-0201.md) : preuve durcie aux
trois sites — deux textes non vides après strip() — et ponctuation du bilan réparée
(le point se déplace à la fin quand le segment muet s'y ajoute).
Vitesse : rapide — analyse statique d'un petit fichier JSON, à la demande.
"""

import json
import math
import sys
from fractions import Fraction

LABELS = {"fact", "calculation", "analysis", "hypothesis"}
STATUTS = {"confirmed", "contested", "undetermined", "refuted"}
CONFIANCES = {"low", "medium", "high"}
OPERATIONS = {"somme", "difference", "ratio"}


def est_entier_ou_null(v):
    return v is None or (isinstance(v, int) and not isinstance(v, bool))


def texte_non_vide(v):
    """Texte portant réellement quelque chose : une chaîne non blanche après strip().
    Durcissement du 02/01/2027 (second retour Claude relayé par Fabrice sur la tête
    v1.8.5, grief reproduit E-repro-claude2-v185.log avant correctif) : les tests de
    vérité simple avalaient True et « » blanc comme preuves valides, aux trois sites
    où la preuve est lue."""
    return isinstance(v, str) and bool(v.strip())


def arrondi_plus_proche(x):
    """Arrondi à l'entier le plus proche, demi vers le haut — round() de Python étant
    l'arrondi du pair, la convention déclarée exige « le plus proche » sans ambiguïté.
    x peut être un Fraction : l'arrondi est alors EXACT, y compris pile sur une bordure .5."""
    return int(math.floor(x + Fraction(1, 2))) if x >= 0 else -int(math.floor(-x + Fraction(1, 2)))


def main():
    if len(sys.argv) != 2:
        print("Usage : python3 verifier_sortie_json.py <fichier.json>")
        return 2
    chemin = sys.argv[1]
    try:
        with open(chemin, encoding="utf-8") as f:
            doc = json.load(f)
    except OSError as e:
        print("[ECART] lecture : %s" % e)
        return 2
    except (UnicodeError, ValueError) as e:
        # Revue GLM-5.4 01/01, point 1.2 : utf-8 invalide et JSON malformé levait une
        # traceback brute là où le dépôt s'impose partout ailleurs « refus nommé rc 2 ».
        print("[ECART] lecture : entrées illisibles (%s)" % e)
        return 2
    if not isinstance(doc, dict):
        print("[ECART] structure : la racine doit être un objet JSON unique.")
        return 1

    # Profondeur bornée AVANT toute traversée (revue croisée coder+cyber 01/01, F7 ; copie
    # du comparateur à dessein — chaque script reste portable seul). Pile explicite.
    PROFONDEUR_MAX = 500
    pile = [(doc, 1)]
    while pile:
        noeud, prof = pile.pop()
        if prof > PROFONDEUR_MAX:
            print("[ECART] structure : profondeur JSON > %d — document hostile ou cassé,"
                  " traversée refusée." % PROFONDEUR_MAX)
            return 2
        if isinstance(noeud, dict):
            for v in noeud.values():
                pile.append((v, prof + 1))
        elif isinstance(noeud, list):
            for v in noeud:
                pile.append((v, prof + 1))

    ecarts = []
    ok = []

    def defaut(msg):
        ecarts.append(msg)

    # --- established_facts[] -----------------------------------------------
    faits = {}
    ef = doc.get("established_facts")
    if not isinstance(ef, list) or not ef:
        defaut("structure : established_facts[] absent ou vide.")
    else:
        for i, fait in enumerate(ef):
            where = "established_facts[%d]" % i
            if not isinstance(fait, dict):
                defaut("%s : n'est pas un objet." % where)
                continue
            fid = fait.get("id")
            if not fid or not isinstance(fid, str):
                defaut("%s : id manquant ou non texte." % where)
                continue
            if fid in faits:
                defaut("%s : id dupliqué (%s)." % (where, fid))
                continue
            ev = fait.get("evidence")
            if not (isinstance(ev, dict) and texte_non_vide(ev.get("source_id"))
                    and texte_non_vide(ev.get("locator"))):
                defaut("%s (%s) : evidence {source_id, locator} manquante, vide ou pas"
                       " deux textes non vides." % (where, fid))
            faits[fid] = fait.get("value_cents")
        ok.append("established_facts : %d fait(s) lu(s), ids uniques." % len(faits))

    # --- champs *_cents quelconques : entiers ou null ------------------------
    # SEUL propriétaire du contrôle de typage des champs *_cents : ni la boucle
    # established_facts ni verifier_computation ne repassent par ici en double.
    def scanner_cents(noeud, chemin_cle):
        if isinstance(noeud, dict):
            for cle, val in noeud.items():
                if cle.endswith("_cents") and not est_entier_ou_null(val):
                    defaut("%s : champ « %s » = %r — doit être un entier ou null."
                           % (chemin_cle, cle, val))
                else:
                    scanner_cents(val, "%s.%s" % (chemin_cle, cle))
        elif isinstance(noeud, list):
            for j, val in enumerate(noeud):
                scanner_cents(val, "%s[%d]" % (chemin_cle, j))

    scanner_cents(doc, "racine")

    # --- claims[] -------------------------------------------------------------
    # État « zéro parole » toléré nommément (v1.7.11) : l'extracteur produit un paquet sans
    # aucun claim tant qu'aucune oracle n'est citée — sa notice le déclare et c'était un
    # faux écart systématique quand le vérificateur exigeait une liste non vide. Absent ou
    # liste vide deviennent un état nommé qui passe ; les contrôles durs restent : toute
    # hypothèse visant un claim inexistant tombe en écart, rien ne passe muet par cette
    # porte. Typage strict depuis le rapport copilote du 02/01/2027 (défaut reproduit puis
    # corrigé) : l'état « zéro parole » est réservé à absent ou liste vide ; tout autre
    # type non-liste ({}, texte, nombre…) est un défaut nommé, jamais un silence. Second
    # passage copilote du même jour (faux RAS null reproduit puis corrigé) : null EXPLICITE
    # n'est pas absent — il tombe en défaut nommé NoneType comme les autres types non-listes.
    claims_ids = set()
    cl = doc.get("claims")
    if "claims" not in doc or (isinstance(cl, list) and not cl):
        ok.append("claims[] absent ou liste vide — état déclaré de la notice extracteur "
                  "(zéro parole tant qu'aucune oracle n'est citée) ; aucune affirmation à "
                  "contrôler ici.")
    elif not isinstance(cl, list):
        defaut("claims[] : type attendu liste, reçu %s — l'état « zéro parole » ne couvre que "
               "absent ou liste vide ; tout autre type est un défaut nommé (rapport copilote "
               "du 02/01/2027)." % type(cl).__name__)
    else:
        for i, c in enumerate(cl):
            where = "claims[%d]" % i
            if not isinstance(c, dict):
                defaut("%s : n'est pas un objet." % where)
                continue
            cid = c.get("id")
            if not cid or not isinstance(cid, str):
                defaut("%s : id manquant ou non texte." % where)
                continue
            if cid in claims_ids:
                defaut("%s : id dupliqué (%s)." % (where, cid))
                continue
            claims_ids.add(cid)
            if c.get("label") not in LABELS:
                defaut("%s (%s) : label %r hors fact/calculation/analysis/hypothesis."
                       % (where, cid, c.get("label")))
            if c.get("status") not in STATUTS:
                defaut("%s (%s) : status %r hors confirmed/contested/undetermined/refuted."
                       % (where, cid, c.get("status")))
            if c.get("confidence") not in CONFIANCES:
                defaut("%s (%s) : confidence %r hors low/medium/high."
                       % (where, cid, c.get("confidence")))
            ev = c.get("evidence")
            if isinstance(ev, dict):
                if not (texte_non_vide(ev.get("source_id")) and texte_non_vide(ev.get("locator"))):
                    defaut("%s (%s) : evidence (objet unique) sans source_id et locator en"
                           " deux textes non vides." % (where, cid))
            elif isinstance(ev, list):
                if not ev:
                    defaut("%s (%s) : evidence absente ou vide — toute affirmation porte sa source."
                           % (where, cid))
                for j, e in enumerate(ev):
                    if not (isinstance(e, dict) and texte_non_vide(e.get("source_id"))
                            and texte_non_vide(e.get("locator"))):
                        defaut("%s (%s) : evidence[%d] sans source_id et locator en deux"
                               " textes non vides." % (where, cid, j))
            else:
                defaut("%s (%s) : evidence absente, vide ou en forme non lue (attendu : objet unique"
                       " {source_id, locator} ou liste de tels objets)." % (where, cid))
            comp = c.get("computation")
            if comp is not None:
                verifier_computation(cid, c, comp, faits, defaut)
            # Claims MUETS signalés (revue GLM-5.4 01/01, point 1.7) : un claim sans
            # computation NI question visée ne portera jamais de clé sémantique — le
            # comparateur le déclarera « sans clé » à chaque jeu. Le gabarit SKILL liste
            # la question comme champ de tout claim ; ce n'est pas un refus mais un défaut
            # nommé pour que le rendu soit réparable avant dépôt.
            qv = c.get("question visée") or c.get("question_visee") or c.get("question")
            if comp is None and not (isinstance(qv, str) and qv.strip()):
                defaut("%s (%s) : ni computation ni question visée — claim muet, aucune clé"
                       " sémantique possible (gabarit : tout claim porte sa question)." % (where, cid))
        ok.append("claims : %d affirmation(s) lue(s), ids uniques." % len(claims_ids))

    # --- hypotheses[] -----------------------------------------------------------
    hy = doc.get("hypotheses")
    if "hypotheses" in doc and not isinstance(hy, list):
        defaut("hypotheses : type attendu liste, reçu %s — un type présent non-liste est un "
               "défaut nommé, plus jamais ignoré en silence (rapport copilote 02/01/2027)."
               % type(hy).__name__)
    elif isinstance(hy, list):
        for i, h in enumerate(hy):
            where = "hypotheses[%d]" % i
            if not isinstance(h, dict):
                defaut("%s : n'est pas un objet." % where)
                continue
            hid = h.get("id", "?")
            # Plausibilité contrôlée (revue GLM-5.4 01/01, point 1.7 bis) : le gabarit SKILL
            # l.547 borne low/medium/high/undetermined ; le vérificateur bornait déjà status
            # et confidence des claims, pas celle-ci. Absente = non contrôlée (optionnelle).
            pl = h.get("plausibility")
            if pl is not None and pl not in {"low", "medium", "high", "undetermined"}:
                defaut("%s (%s) : plausibility %r hors low/medium/high/undetermined." % (where, hid, pl))
            if h.get("claim_id") not in claims_ids:
                defaut("%s (%s) : claim_id %r ne désigne aucun claim existant."
                       % (where, hid, h.get("claim_id")))
            for cle in ("arguments_for", "arguments_against"):
                args = h.get(cle)
                if args is None:
                    continue
                if not isinstance(args, list):
                    defaut("%s (%s) : %s doit être une liste d'ids de claims."
                           % (where, hid, cle))
                    continue
                for a in args:
                    if a not in claims_ids:
                        defaut("%s (%s) : %s contient %r — id de claim inconnu."
                               % (where, hid, cle, a))
        ok.append("hypotheses : %d présente(s). " % len(hy))

    # --- limitations[] ------------------------------------------------------------
    lim = doc.get("limitations")
    if "limitations" in doc and not isinstance(lim, list):
        defaut("limitations : type attendu liste, reçu %s — un type présent non-liste est un "
               "défaut nommé, plus jamais ignoré en silence (rapport copilote 02/01/2027)."
               % type(lim).__name__)
    elif isinstance(lim, list):
        for i, l in enumerate(lim):
            where = "limitations[%d]" % i
            if not (isinstance(l, dict) and l.get("check") and l.get("reason")
                    and l.get("consequence")):
                defaut("%s : champs check/reason/consequence incomplets." % where)
        ok.append("limitations : %d déclarée(s)." % len(lim))

    # --- bilan ----------------------------------------------------------------------
    print("Vérification de %s" % chemin)
    for ligne in ok:
        print("  [OK]   %s" % ligne.rstrip())
    for ligne in ecarts:
        print("  [ECART] %s" % ligne)
    n_calc = sum(1 for c in (cl or []) if isinstance(c, dict) and c.get("computation"))
    # Claims MUETS du calcul (retour Claude relayé par Fabrice 02/01/2027, grief reproduit
    # avant correctif — sonde 3b du tri E-repro-claude-v184-0201.md) : un claim étiqueté
    # calculation sans bloc computation ne sera jamais recalculé ; computation étant documenté
    # FACULTATIF le rc ne bouge pas, mais le bilan nomme les non-vérifiés au lieu du silence.
    n_muets = sum(1 for c in (cl or []) if isinstance(c, dict)
                  and c.get("label") == "calculation" and c.get("computation") is None)
    ligne_bilan = ("Bilan : %d écart(s), %d computation(s) recalculée(s), %d fait(s) en réserve d'opérandes"
                   % (len(ecarts), n_calc, len(faits)))
    if n_muets:
        ligne_bilan += (" ; %d calcul(s) étiquetés calculation sans bloc computation — non vérifié(s)"
                        " (computation est facultatif, rien ici ne les contrôle)" % n_muets)
    print(ligne_bilan + ".")
    if ecarts:
        print("Verdict : ECARTS SIGNALES — le rédacteur doit réparer ou nommer.")
        return 1
    print("Verdict : RAS — ce qui est vérifiable ici tombe juste.")
    return 0


def verifier_computation(cid, claim, comp, faits, defaut):
    where = "computation du claim %s" % cid
    if not isinstance(comp, dict):
        defaut("%s : n'est pas un objet {operation, operands, result_cents}." % where)
        return
    op = comp.get("operation")
    ops = comp.get("operands")
    res = comp.get("result_cents")
    if op not in OPERATIONS:
        defaut("%s : operation %r hors somme/difference/ratio." % (where, op))
        return
    if not (isinstance(ops, list) and ops):
        defaut("%s : operands absent ou vide." % where)
        return
    vals = []
    inconnus = []
    mauvaises = []
    for o in ops:
        if o not in faits:
            inconnus.append(o)
        elif isinstance(faits[o], bool) or not isinstance(faits[o], int):
            mauvaises.append(o)
        else:
            vals.append(faits[o])
    if inconnus:
        defaut("%s : opérande(s) inconnue(s) des faits établis : %s."
               % (where, ", ".join(str(o) for o in inconnus)))
    if mauvaises:
        defaut("%s : opérande(s) sans valeur entière exploitable (null ou mal typée ;"
               " le champ fautif est nommé par le scan *_cents) : %s."
               % (where, ", ".join(str(o) for o in mauvaises)))
    if inconnus or mauvaises:
        return
    if not est_entier_ou_null(res):
        return  # type de result_cents déjà nommé par le scan *_cents
    if res is None:
        defaut("%s : result_cents null alors que les opérandes portent des valeurs"
               " — calcul non rendu." % where)
        return
    if op == "somme":
        attendu = sum(vals)
    elif op == "difference":
        if len(vals) != 2:
            defaut("%s : difference exige exactement deux opérandes (rendu : %d)."
                   % (where, len(vals)))
            return
        attendu = vals[0] - vals[1]
    else:  # ratio
        if len(vals) != 2:
            defaut("%s : ratio exige exactement deux opérandes (rendu : %d)."
                   % (where, len(vals)))
            return
        if vals[1] == 0:
            defaut("%s : ratio — diviseur nul (%s)." % (where, ops[1]))
            return
        attendu = arrondi_plus_proche(Fraction(vals[0] * 100, vals[1]))
    if res == attendu:
        return
    defaut("%s : %s sur [%s] rendu %s centimes, recalcul %s centimes (écart de %s)."
           % (where, op, ", ".join(ops), res, attendu, abs(res - attendu)))


if __name__ == "__main__":
    try:
        sys.exit(main())
    except TypeError as e:
        # Filet global (retour Claude relayé par Fabrice 02/01/2027, grief reproduit avant
        # correctif) : toute valeur non hachable (liste, objet) atteignant un test
        # d'appartenance — LABELS, STATUTS, CONFIANCES, OPERATIONS, claims_ids, faits —
        # levait une traceback brute en rc 1 là où le dépôt s'impose partout ailleurs
        # « refus nommé rc 2 » (convention B38 pour les entrées illisibles). Le filet nomme
        # la classe de défaut, pas le champ fautif : la cause peut être l'un de ces tests.
        print("[ECART] structure : type inattendu (%s)" % e)
        sys.exit(2)