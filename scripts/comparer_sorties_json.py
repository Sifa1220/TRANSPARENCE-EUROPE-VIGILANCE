#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""comparer_sorties_json.py — localise les écarts entre deux « Sortie JSON pour pipeline ».

LIGNE ROUGE : ce comparateur ne dit JAMAIS qui a raison — il localise.
Python standard seul ; le référentiel est FACULTATIF (sans lui, politique prudente codée ici).
Codes alignés sur verifier_sortie_json.py : 0 RAS, 1 écarts ou avertissements, 2 erreur.
"""
import fnmatch
import hashlib
import json
import sys

SCHEMA_ATTENDU = "1.0"
DEFAUT_ALIAS = ["question visée", "question_visee", "question"]
DEFAUT_REDACTION = ["text", "rationale", "libellé", "piece_decisive", "pièce décisive"]


def refus(message):
    print("[REFUS] %s" % message)
    return 2


def lire_json(chemin):
    try:
        with open(chemin, encoding="utf-8") as f:
            doc = json.load(f)
    except (OSError, UnicodeError, json.JSONDecodeError) as e:
        raise ValueError("lecture %s : %s" % (chemin, e))
    if not isinstance(doc, dict):
        raise ValueError("%s : la racine doit être un objet JSON" % chemin)
    verifie_profondeur(doc, chemin)
    return doc


def sha256_fichier(chemin):
    h = hashlib.sha256()
    with open(chemin, "rb") as f:
        for bloc in iter(lambda: f.read(1 << 20), b""):
            h.update(bloc)
    return h.hexdigest()


def dump_stable(obj):
    return json.dumps(obj, sort_keys=True, ensure_ascii=False)


def canon_evidence(ev):
    """Un evidence objet équivaut à une liste d'un seul élément portant cet objet."""
    if isinstance(ev, list) and len(ev) == 1 and isinstance(ev[0], dict):
        return ev[0]
    return ev


def retirer_redactionnels(obj, champs, compteur):
    if isinstance(obj, dict):
        sortie = {}
        for k, v in obj.items():
            if k in champs:
                compteur.append(k)
                continue
            sortie[k] = retirer_redactionnels(v, champs, compteur)
        return sortie
    if isinstance(obj, list):
        return [retirer_redactionnels(x, champs, compteur) for x in obj]
    return obj


class Ignoreur:
    def __init__(self, motifs):
        self.motifs = list(motifs)
        self.vus = set()

    def ignore(self, chemin):
        for i, motif in enumerate(self.motifs):
            if fnmatch.fnmatch(chemin, motif) or chemin == motif or chemin.startswith(motif + "/"):
                self.vus.add(i)
                return True
        return False

    def jamais_rencontrees(self):
        return [m for i, m in enumerate(self.motifs) if i not in self.vus]


def cle_claim(claim, alias):
    comp = claim.get("computation")
    if isinstance(comp, dict) and comp.get("operation") is not None:
        op = str(comp.get("operation"))
        operands = comp.get("operands") or []
        ops = sorted(dump_stable(o) for o in operands) if op == "somme" else [dump_stable(o) for o in operands]
        return ("C", op, tuple(ops))
    for nom in alias:
        texte = claim.get(nom)
        if isinstance(texte, str) and texte.strip():
            # Le NOM du champ n'entre PAS dans la clé : les alias déclarés à la notice sont
            # précisément les variantes d'une même question entre rendus différents — l'inclure
            # fabriquait de fausses divergences (quatre solos au lieu de deux paires, point 2 du
            # rapport GPT du 01/01, reproduit). Le nom reste visible dans les champs comparés.
            return ("Q", texte.strip())
    return None


def canoniser_aliases(objet, groupes):
    """Renomme récursivement les clés variantes de chaque groupe d'alias en leur forme
    canonique (la première du groupe). Une orthographe DÉCLARÉE alias est une différence de
    REPRÉSENTATION ; la laisser comparer comme du contenu fabriquait des écarts entre rendus
    qui disent la même chose (point 2 du second tour GPT du 01/01).
    Collision (revue croisée coder+cyber 01/01, D4) : quand la forme canonique existe DÉJÀ
    dans le dictionnaire, la variante est un DOUBLON de représentation si sa valeur égale la
    valeur canonique — supprimée ; si elle diffère, elle reste sous son nom et walk nommera
    l'écart (deux contenus différents portés par deux orthographes alias)."""
    if isinstance(objet, list):
        return [canoniser_aliases(x, groupes) for x in objet]
    if not isinstance(objet, dict):
        return objet
    out = {}
    for k, v in objet.items():
        cible = None
        doublon_de = None
        for groupe in groupes:
            if k in groupe and groupe[0] != k:
                # La forme canonique peut être portée par le dict d'origine OU par out déjà
                # construit (deux variantes du même groupe sans la canonique présente) — les
                # deux se traitent pareil : comparer les valeurs, jamais écraser en silence.
                # Revue GLM-5.4 01/01, point 1.4, reproduit ici en importlib avant correctif.
                if groupe[0] not in objet and groupe[0] not in out:
                    cible = groupe[0]
                else:
                    doublon_de = groupe[0]
                break
        nv = canoniser_aliases(v, groupes)
        if cible is not None:
            out[cible] = nv
        elif doublon_de is not None:
            ref = objet[doublon_de] if doublon_de in objet else out[doublon_de]
            canon_nv = canoniser_aliases(ref, groupes)
            if dump_stable(nv) == dump_stable(canon_nv):
                continue  # doublon de représentation : la forme canonique porte déjà ce contenu
            out[k] = nv   # valeur différente sous orthographe alias : reste, walk nommera l'écart
        else:
            out[k] = nv
    return out


PROFONDEUR_MAX = 500


def verifie_profondeur(objet, chemin):
    """Profondeur JSON bornée (revue croisée coder+cyber 01/01, F7) : toutes les traversées
    du comparateur sont récursives ; un document imbriqué à des milliers de niveaux y plantait
    en RecursionError. Pile EXPLICITE ici (pas de recursionlimit), refus nommé AVANT toute
    traversée."""
    pile = [(objet, 1)]
    while pile:
        noeud, prof = pile.pop()
        if prof > PROFONDEUR_MAX:
            raise ValueError("%s : profondeur JSON > %d — document hostile ou cassé, traversée refusée"
                             % (chemin, PROFONDEUR_MAX))
        if isinstance(noeud, dict):
            for v in noeud.values():
                pile.append((v, prof + 1))
        elif isinstance(noeud, list):
            for v in noeud:
                pile.append((v, prof + 1))


def pointer(base, i_a, i_b):
    if i_a == i_b:
        return "%s/%d" % (base, i_a)
    return "A:%s/%d B:%s/%d" % (base, i_a, base, i_b)


def walk(a, b, chemin, ecarts, ignor):
    if ignor.ignore(chemin):
        return
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            sous = "%s/%s" % (chemin, k)
            if k not in a:
                ecarts.append((sous, "présent seulement dans B", repr(b[k])[:60], None))
            elif k not in b:
                ecarts.append((sous, "présent seulement dans A", repr(a[k])[:60], None))
            else:
                walk(a[k], b[k], sous, ecarts, ignor)
        return
    if isinstance(a, list) and isinstance(b, list):
        if chemin.endswith("/evidence"):
            walk(canon_evidence(a), canon_evidence(b), chemin, ecarts, ignor)
            return
        si_a, si_b = sorted(map(dump_stable, a)), sorted(map(dump_stable, b))
        if si_a != si_b:
            ecarts.append((chemin, "liste dissemblable (A %d éléments, B %d)" % (len(a), len(b)), dump_stable(a)[:80], dump_stable(b)[:80]))
        return
    if type(a) is not type(b):
        def nomme(v):
            return "booléen" if isinstance(v, bool) else type(v).__name__
        ecarts.append((chemin, "TYPE différent (%s vs %s)" % (nomme(a), nomme(b)), repr(a)[:60], repr(b)[:60]))
        return
    if a != b:
        ecarts.append((chemin, "valeur différente", repr(a)[:60], repr(b)[:60]))


def appairer_semantique(doc_a, doc_b, nom, clef_fn, ecarts, nom_entree):
    """Clé sémantique d'abord ; un solo reste solo, nommé « présente seulement dans … ».
    Jamais de rattrapage par rang : la notice (comparison.appariement) interdit le repli sur
    l'id ni sur la position — premier rapport copilote GitHub du 01/01/2027, grief confirmé
    au disque. Un défaut pointé produit donc deux écarts nommés plutôt qu'un appariement
    trompeur entre deux entrées qui ne portent pas la même affirmation.
    nom = clé du dictionnaire ; les pointeurs affichés portent le chemin '/nom/...'."""
    base = "/" + nom
    mapa, mapb = {}, {}
    for lettres, doc, cible in (("A", doc_a, mapa), ("B", doc_b, mapb)):
        liste = doc.get(nom) or []
        for i, item in enumerate(liste):
            if not isinstance(item, dict):
                ecarts.append(("%s/%d (dans %s)" % (base, i, lettres), "entrée non-objet dans la liste", None, None))
                continue
            cle = clef_fn(item)
            if cle is None:
                ecarts.append(("%s/%d (dans %s)" % (base, i, lettres), "%s sans clé sémantique (ni computation ni question visée reconnue)" % nom_entree, None, None))
                continue
            if cle in cible:
                raise ValueError("%s : deux entrées même clé dans le document %s — jamais d'appariement silencieux" % (base, lettres))
            cible[cle] = i
    paires = [(mapa[c], mapb[c]) for c in sorted(set(mapa) & set(mapb), key=dump_stable)]
    solos_a = sorted(i for c, i in mapa.items() if c not in mapb)
    solos_b = sorted(j for c, j in mapb.items() if c not in mapa)
    for i in solos_a:
        ecarts.append(("%s/%d (dans A)" % (base, i), "présente seulement dans A", dump_stable(doc_a[nom][i])[:80], None))
    for j in solos_b:
        ecarts.append(("%s/%d (dans B)" % (base, j), "présente seulement dans B", None, dump_stable(doc_b[nom][j])[:80]))
    return paires


def comparer(a_path, b_path, ref_path, mode_force):
    doc_a = lire_json(a_path)
    doc_b = lire_json(b_path)

    # Typage strict des quatre listes (rapport copilote du 02/01/2027 relayé par Fabrice,
    # défaut reproduit puis corrigé ; second passage du même jour : null EXPLICITE n'est pas
    # absent — la garde est par PRÉSENCE de clé, un null déclaré devient écart nommé NoneType) :
    # une clé présente dont la valeur n'est pas une liste est un écart nommé ; la valeur est
    # ramenée à liste vide pour que TOUTES les comparaisons aval (appairage sémantique, ids,
    # références, limitations) voient une structure saine — plus jamais d'équivalence
    # silencieuse entre {} et [] ni de faux RAS sur entrée mal typée ni sur null.
    ecarts_typage = []
    for cle in ("established_facts", "claims", "hypotheses", "limitations"):
        for lettres, doc in (("A", doc_a), ("B", doc_b)):
            v = doc.get(cle)
            if cle in doc and not isinstance(v, list):
                ecarts_typage.append(("/%s" % cle, "%s : type attendu liste, reçu %s — structure mal typée nommée, jamais traitée comme vide (rapport copilote 02/01/2027)" % (lettres, type(v).__name__), None, None))
                doc[cle] = []

    alias, redaction, ignores, mode = DEFAUT_ALIAS, DEFAUT_REDACTION, [], "audit"
    ref_sha = "-"
    if ref_path:
        ref = lire_json(ref_path)
        if ref.get("schema_version") != SCHEMA_ATTENDU:
            return refus("schema_version %r inconnue du comparateur (attendu %r)" % (ref.get("schema_version"), SCHEMA_ATTENDU))
        conf = ref.get("comparison")
        if not isinstance(conf, dict):
            return refus("section comparison absente ou invalide dans la notice")
        if conf.get("mode_defaut") in ("audit", "strict"):
            mode = conf.get("mode_defaut")
        if isinstance(conf.get("alias_cles_question"), list):
            alias = [x for x in conf["alias_cles_question"] if isinstance(x, str)] or DEFAUT_ALIAS
        if isinstance(conf.get("champs_redactionnels_audit"), list):
            redaction = [x for x in conf["champs_redactionnels_audit"] if isinstance(x, str)] or DEFAUT_REDACTION
        if isinstance(conf.get("ignore_paths"), list):
            ignores = [x for x in conf["ignore_paths"] if isinstance(x, str)]
        ref_sha = sha256_fichier(ref_path)
    if mode_force in ("audit", "strict"):
        mode = mode_force

    compteur = []
    a_cmp = retirer_redactionnels(doc_a, redaction, compteur) if mode == "audit" else doc_a
    b_cmp = retirer_redactionnels(doc_b, redaction, compteur) if mode == "audit" else doc_b
    # Canonisation des noms de champs déclarés ALIAS avant toute comparaison (second tour GPT,
    # point 2) : « question visée » et « question_visee » sont deux écritures d'une même question
    # entre rendus différents — la représentation ne doit pas se comparer comme du contenu.
    a_cmp = canoniser_aliases(a_cmp, [alias])
    b_cmp = canoniser_aliases(b_cmp, [alias])
    ignor = Ignoreur(ignores)
    ecarts = list(ecarts_typage)

    try:
        for lettres, doc in (("A", doc_a), ("B", doc_b)):
            ids = [dump_stable(f.get("id")) for f in (doc.get("established_facts") or [])]
            if len(ids) != len(set(ids)):
                return refus("document %s : ids d'established_facts dupliqués — jamais d'appariement silencieux" % lettres)

        # Ids de CLAIMS dupliqués refusés au même titre (revue GLM-5.4 01/01, point 1.3) :
        # mapa_* est une dict-comprehension qui gardait silencieusement le dernier claim
        # portant un id répété — deux claims CDUP de questions différentes comparaient RAS.
        # Le vérificateur refuse déjà les ids de faits ; les claims suivent la même règle.
        for lettres, doc in (("A", doc_a), ("B", doc_b)):
            cids = [str(c.get("id")) for c in (doc.get("claims") or [])
                    if isinstance(c, dict) and c.get("id") is not None]
            if len(cids) != len(set(cids)):
                return refus("document %s : ids de claims dupliqués — jamais d'appariement silencieux" % lettres)

        paires_faits = appairer_semantique(a_cmp, b_cmp, "established_facts", lambda f: ("F", dump_stable(f.get("id"))) if f.get("id") is not None else None, ecarts, "fait établi")
        for i, j in paires_faits:
            walk(a_cmp["established_facts"][i], b_cmp["established_facts"][j], pointer("/established_facts", i, j), ecarts, ignor)

        # Aides de référence (point 1 du second tour GPT, étendu par son propre scénario) :
        # un numéro de claim LOCAL (C7 d'un côté, C1 de l'autre) est une étiquette de
        # REPRÉSENTATION — ni dans les claims pairés eux-mêmes, ni dans les références des
        # hypothèses. Chaque id reconnu devient l'étiquette « porteur: » du claim sémantique
        # résolu ; les inconnues voyagent telles quelles. Définitions AVANT la boucle de
        # claims pour que les deux usages partagent la même étiquette.
        mapa_a = {str(c.get("id")): i for i, c in enumerate(doc_a.get("claims") or []) if isinstance(c, dict) and c.get("id") is not None}
        mapa_b = {str(c.get("id")): j for j, c in enumerate(doc_b.get("claims") or []) if isinstance(c, dict) and c.get("id") is not None}

        def carte_refs(claims, mapping_carriere):
            labels = {}
            for cid, idx in mapping_carriere.items():
                if isinstance(idx, int) and 0 <= idx < len(claims) and isinstance(claims[idx], dict):
                    k = cle_claim(claims[idx], alias)
                    if k is not None:
                        # Cle ENTIERE, jamais tronquee : ces etiquettes portent des valeurs de
                        # COMPARAISON (ids normalises + references des hypotheses), pas de l'affichage.
                        # Tronquer a 60 faisait fusionner deux cles longues au prefixe commun en une
                        # seule etiquette — un faux RAS sur permutation d'hypotheses (reserve du
                        # troisieme tour GPT, reproduite au disque avant correctif ; banc B24). La
                        # troncature reste son office dans les SEULS messages d'ecart lisibles.
                        labels[cid] = "porteur:" + dump_stable(k)
            return labels

        refs_a = carte_refs(a_cmp.get("claims") or [], mapa_a)
        refs_b = carte_refs(b_cmp.get("claims") or [], mapa_b)

        def normaliser_refs(objet, labels):
            if isinstance(objet, str):
                return labels.get(objet, objet)
            if isinstance(objet, list):
                return [normaliser_refs(x, labels) for x in objet]
            if isinstance(objet, dict):
                return {k: normaliser_refs(v, labels) for k, v in objet.items()}
            return objet

        paires_claims = appairer_semantique(a_cmp, b_cmp, "claims", lambda c: cle_claim(c, alias), ecarts, "claim")
        for i, j in paires_claims:
            ca, cb = a_cmp["claims"][i], b_cmp["claims"][j]
            ka, kb = cle_claim(ca, alias), cle_claim(cb, alias)
            if ka is not None:
                ca = dict(ca); ca["id"] = "porteur:" + dump_stable(ka)   # cle entiere : valeur de comparaison, pas d'affichage
            if kb is not None:
                cb = dict(cb); cb["id"] = "porteur:" + dump_stable(kb)
            walk(ca, cb, pointer("/claims", i, j), ecarts, ignor)

        # hypotheses : groupees par la cle resolue de leur claim porteur via la carte d'alignement.
        # Les ids ne voyagent pas entre rendus differents (mesure 31/12) ; une chaine brute ou la
        # position produirait du bruit sur chaque hypothese. Second tour GPT (01/01) : la
        # comparaison finale gardait les IDS BRUTS (C7 d'un côté, C1 de l'autre pour le MÊME
        # claim — reproduit en dissemblance) — chaque référence à un claim local devient
        # l'étiquette du claim porteur résolu avant comparaison ; les inconnues voyagent telles
        # quelles, l'ordre des listes reste comparé.
        align, align_inv = {}, {}
        for i, j in paires_claims:
            align[i] = j
            align_inv[j] = i

        # mapa_*, carte_refs et normaliser_refs sont définies plus haut (avant la boucle de
        # claims) : les deux usages partagent la même étiquette « porteur: ».
        def prep_hyp(doc, claims, mapping_carriere, labels):
            g = {}
            for i, h in enumerate(doc.get("hypotheses") or []):
                if not isinstance(h, dict):
                    ecarts.append(("/hypotheses/%d" % i, "entrée non-objet", None, None))
                    continue
                cid = str(h.get("claim_id"))
                carriere = mapping_carriere.get(cid)
                cle_g = "CARTE-INCONNU" if carriere is None else dump_stable(cle_claim(claims[carriere], alias))
                g.setdefault(cle_g, []).append((i, dump_stable(normaliser_refs(h, labels))))
            return g

        ga = prep_hyp(a_cmp, a_cmp.get("claims") or [], mapa_a, refs_a)
        gb = prep_hyp(b_cmp, b_cmp.get("claims") or [], mapa_b, refs_b)
        for cle_g in sorted(set(ga) | set(gb)):
            da = [x for _, x in ga.get(cle_g, [])]
            db = [x for _, x in gb.get(cle_g, [])]
            if sorted(da) != sorted(db):
                ia = ",".join(str(i) for i, _ in ga.get(cle_g, []))
                jb = ",".join(str(j) for j, _ in gb.get(cle_g, []))
                ecarts.append(("hypothèses liées au claim %s : A[/hypotheses/%s] B[/hypotheses/%s]" % (cle_g[:40], ia or "-", jb or "-"),
                               "dissemblables (A %d, B %d)" % (len(da), len(db)), dump_stable(da)[:80], dump_stable(db)[:80]))

        lims_a = sorted(map(dump_stable, a_cmp.get("limitations") or []))
        lims_b = sorted(map(dump_stable, b_cmp.get("limitations") or []))
        if lims_a != lims_b:
            ecarts.append(("/limitations", "multiset dissemblable (A %d, B %d)" % (len(lims_a), len(lims_b)), dump_stable(lims_a)[:80], dump_stable(lims_b)[:80]))

        hors = {"established_facts", "claims", "hypotheses", "limitations"}
        for k in sorted((set(a_cmp) | set(b_cmp)) - hors):
            sous = "/%s" % k
            if k not in a_cmp:
                ecarts.append((sous, "présent seulement dans B", repr(b_cmp[k])[:60], None))
            elif k not in b_cmp:
                ecarts.append((sous, "présent seulement dans A", repr(a_cmp[k])[:60], None))
            else:
                walk(a_cmp[k], b_cmp[k], sous, ecarts, ignor)
    except ValueError as e:
        return refus(str(e))

    jamais = ignor.jamais_rencontrees()
    print("# comparaison %s vs %s — mode %s" % (a_path, b_path, mode))
    print("# sha256(A)=%s\n# sha256(B)=%s\n# sha256(notice)=%s" % (sha256_fichier(a_path), sha256_fichier(b_path), ref_sha))
    if mode == "audit":
        passes = ", ".join(sorted(set(compteur))) if compteur else "aucun"
        print("# champs rédactionnels passés sous audit : %d (%s)" % (len(compteur), passes))
    for motif in jamais:
        print("[AVERTISSEMENT] ignore_paths jamais rencontré : %s" % motif)
    if ecarts:
        print("[ÉCARTS] %d — le comparateur localise, il ne tranche pas :" % len(ecarts))
        for chemin, motif, va, vb in ecarts:
            ligne = "[ÉCART] %s : %s" % (chemin, motif)
            if va is not None and vb is not None:
                ligne += " (A=%s | B=%s)" % (va, vb)
            print(ligne)
        return 1
    if jamais:
        return 1
    print("[RAS] aucun écart sur le périmètre comparé.")
    return 0


def main():
    argv = sys.argv[1:]
    mode_force = None
    positionnels = []
    i = 0
    while i < len(argv):
        if argv[i] == "--mode":
            if i + 1 >= len(argv) or argv[i + 1] not in ("audit", "strict"):
                print("USAGE : --mode audit|strict")
                return 2
            mode_force = argv[i + 1]
            i += 2
            continue
        positionnels.append(argv[i])
        i += 1
    if len(positionnels) < 2 or len(positionnels) > 3:
        print("USAGE : python3 comparer_sorties_json.py A.json B.json [REFERENTIEL.json] [--mode audit|strict]")
        return 2
    try:
        return comparer(positionnels[0], positionnels[1], positionnels[2] if len(positionnels) == 3 else None, mode_force)
    except ValueError as e:
        return refus(str(e))


if __name__ == "__main__":
    sys.exit(main())
