#!/usr/bin/env python3
"""Reconstruction déterministe de l'écart 0,49 EUR — spécimen FTS2025-4500104149_00010.

Python 3 (bibliothèque standard seule).
Usage : python3 reconstruct_fts_4500104149.py <chemin-du-csv>.
Entrée attendue : 2025_FTS_dataset_en.csv, sha256 744489b8…ec20, 81 781 874 octets.
Résultat attendu : écart_total_contracte 0.49 EUR + offsets cités dans PROCEDURE-MARCHE-ARRIERE.md.
Méthode : toutes les positions sont calculées en OCTETS bruts ; la recherche
d'aiguilles s'exécute dans la ligne brute, décodée uniquement pour l'analyse csv.reader — les
offsets publiés ne dépendent donc pas de la présence ou non de caractères multioctets avant un champ.
"""
import sys, os, csv, hashlib
from decimal import Decimal

CSV = sys.argv[1] if len(sys.argv) > 1 else "2025_FTS_dataset_en.csv"

if not os.path.exists(CSV):
    sys.exit("ERREUR: fichier introuvable : %s" % CSV)
# Garde Python 3.11 nommée (revue GLM-5.4 01/01, point 2) : hashlib.file_digest est le
# prérequis documenté du skill ; sans elle ce script plantait en AttributeError brut sous
# 3.10 là où l'extracteur refuse proprement. Message nommé avant tout usage.
if not hasattr(hashlib, "file_digest"):
    sys.exit("ERREUR: Python 3.11 ou plus requis (hashlib.file_digest absent) — version courante %s" % __import__("sys").version.split()[0])
# F8/D6/D7 (revue croisée coder+cyber 01/01) : taille vérifiée AVANT toute lecture (un
# /dev/zero, un FIFO ou un fichier géant ne charge plus rien en mémoire), puis empreinte
# PAR BLOCS (file_digest stream), et seulement ensuite le chargement en mémoire — borné
# par la taille déjà contrôlée. Le decode du spécimen devient explicite utf-8.
_taille = os.path.getsize(CSV)
if _taille != 81781874:
    sys.exit("ERREUR: taille attendue 81781874 octets, obtenu %d pour %s" % (_taille, CSV))
with open(CSV, "rb") as _f:
    _h = hashlib.file_digest(_f, "sha256").hexdigest()
if _h != "744489b877f16d218a57cfded3b5e0e994d4c2d16ceb6a0b5f5112abaf56ec20":
    sys.exit("ERREUR: sha256 inattendu pour %s" % CSV)
data = open(CSV, "rb").read()
key = b"4500104149.00010,"
occurrences = data.count(key)
if occurrences != 1:
    sys.exit("ERREUR: clé %r attendue une seule fois dans l'export, trouvé %d — ancrage ambigu, compléter le motif avant jeu" % (key.decode(), occurrences))
s = data.index(key)
line_start = data.rfind(b"\n", 0, s) + 1
line_end = data.find(b"\n", line_start)
if line_end == -1:  # clé en fin de fichier sans saut de ligne final : la ligne court jusqu'à EOF
    line_end = len(data)
try:
    raw = data[line_start:line_end].decode("utf-8")
except UnicodeDecodeError as e:
    sys.exit("ERREUR: ligne du spécimen illisible en utf-8 (%s)" % e)
row = next(csv.reader([raw]))
hdr = next(csv.reader([open(CSV, encoding="utf-8").readline().rstrip("\n")]))
print("csv_taille_octets", len(data))
print("csv_sha256", hashlib.sha256(data).hexdigest())
print("ligne_offset_debut", line_start, "| ligne_octets", line_end - line_start)
raw_b = data[line_start:line_end]
cur = -1
for i in (18, 22, 23, 24):
    needle = row[i].encode()
    cur = raw_b.find(needle, cur + 1)
    print("champ[%d]" % i, "=", hdr[i], "->", row[i], "offset_ligne=", cur)
a = Decimal(row[18].replace(",", "")); b = Decimal(row[22].replace(",", ""))
print("contracte(col19)", a, "| total_A+B(col23)", b, "| consume(col24)", row[23])
print("écart_total_contracte", b - a, "EUR")
# octet nomme : les chiffres « .51 » du champ contracte — positions en OCTETS bruts
needle_a = b'"252,001.51"'
needle_b = b'"252,002.00"'
pos = raw_b.index(needle_a)
off = line_start + pos
print("premier_champ_25200151_offset_absolu", off)
frac_off = off + raw_b[pos:].index(b".51") + 1
print("chiffres_fraction_51_offset_absolu", frac_off, "-> hex", data[frac_off:frac_off+2].hex())
print("guillemet_fermant_offset_absolu", frac_off + 2, "-> hex", data[frac_off+2:frac_off+3].hex())
posb = raw_b.index(needle_b)
offb = line_start + posb
print("champ_plafond_252002_offset_absolu", offb, "-> contenu", data[offb:offb+12])
