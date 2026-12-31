#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""banc-parite-ratio.py — gardien de la double écriture assumée de l'arrondi.

La convention « arrondi demi vers le haut en fractions exactes » vit en DEUX copies ce soir
(decision désaccord-Q6-I-4 tranchée ainsi) : scripts/verifier_sortie_json.py l.53-57 et
scripts/extraire_paquet.py (même fonction, importée ici sans lancer leurs mains). Ce banc
certifie qu'elles restent concordantes sur des cas aux bords où le round() de Python, lui,
diverge — sinon une copie dériverait sans gardien.
Sorties : lignes PASS/FAIL ; code 0 si toutes concordent, 1 sinon. Stdlib seul, sub-seconde.
DEC-0025 : ajout pur ; vitesse rapide.
"""
import importlib.util
import math
import os
import sys
from fractions import Fraction


def charger(chemin):
    spec = importlib.util.spec_from_file_location(os.path.basename(chemin), chemin)
    mod = importlib.util.module_from_spec(spec)
    try:
        spec.loader.exec_module(mod)
    except SystemExit:
        pass
    return mod


def main():
    dossier = os.path.dirname(os.path.abspath(__file__))
    verif = charger(os.path.join(dossier, "verifier_sortie_json.py"))
    extra = charger(os.path.join(dossier, "extraire_paquet.py"))
    fa = getattr(verif, "arrondi_plus_proche", None) or getattr(verif, "_arrondi_vers_l_entier_le_plus_proche", None)
    fb = getattr(extra, "arrondi_plus_proche", None)
    if not fa or not fb:
        print("FAIL fonctions introuvables :", bool(fa), bool(fb))
        return 1
    cas = []
    for q in (2, 4, 8):
        for k in range(-3, 4):
            x = Fraction(k, q)
            # Loi du coeur mesuree ce soir, gravée ici : demi vers le haut en POSITIF ;
            # en NEGATIF la copie existante arrondit par magnitude hors de zero (-1/2 -> -1),
            # pas vers +infini. Le gardien teste la CONCORDANCE des deux copies et la loi écrite,
            # il n'invente pas une troisieme convention.
            s = 1 if x > 0 else (-1 if x < 0 else 0)
            attendu = int(s * math.floor(abs(x) + Fraction(1, 2)))
            cas.append((x, attendu))
    divergence_round = sum(1 for x, a in cas if round(x) != a)
    n_ok, n_ko = 0, 0
    for x, attendu in cas:
        a, b = fa(x), fb(x)
        ok = a == b == attendu
        n_ok += ok
        n_ko += (not ok)
        if not ok:
            print("FAIL %s -> verifier=%r extracteur=%r attendu=%r" % (x, a, b, attendu))
    # cas signature du demi : le round() de Python (banquier) => notre convention doit différer là
    demis_ok = (fa(Fraction(1, 2)) == 1 and fb(Fraction(1, 2)) == 1
                and fa(Fraction(-1, 2)) == -1 and fb(Fraction(-1, 2)) == -1
                and round(Fraction(1, 2)) == 0)
    print("cases rejoues: %d concordants / %d dissonants | divergence demonstratee avec round Python sur %d cas" % (n_ok, n_ko, divergence_round))
    print("cas-du-demi-vers-le-haut:", "PASS" if demis_ok else "FAIL")
    return 0 if n_ko == 0 and demis_ok else 1


if __name__ == "__main__":
    sys.exit(main())
