#!/usr/bin/env bash
# run-publics.sh — bancs publics du skill transparence-europe-vigilance.
# Formalise les bancs du 31/12 soir (spécimens réels UPWAVE 691799 et MY-FI 101000719,
# pièces de mesure restées côté mainteneur) avec des fixtures SYNTHETIQUES autoporteurs : rien ne dépend des chemins de la maison,
# le dossier tests/ voyage tel quel dans une publication.
# Usage : bash tests/run-publics.sh   (depuis la racine du skill ou ailleurs)
# Codes : 0 si tous les bancs passent, 1 sinon. Stdlib Python seule, sub-seconde.
# DEC-0025 : ajout pur (ne remplace rien) ; vitesse rapide.
set -u
# Garde de prérequis (revue GLM-5.4 01/01, point 2) : le skill documente Python 3.11+
# (hashlib.file_digest). Sous 3.10 les bancs plantaient en traceback ; message nommé ici.
PYV=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null || echo "0.0")
case "$PYV" in
    3.1[1-9]|[3-9].[0-9]*) : ;;
    *) echo "PRÉREQUIS : Python 3.11 ou plus requis (courant : $PYV) — hashlib.file_digest absent" >&2; exit 1 ;;
esac
ICI="$(cd "$(dirname "$0")" && pwd)"
RACINE="$(dirname "$ICI")"
SCR="$RACINE/scripts"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
N_ECHECS=0
pass() { printf '[PASS] %s\n' "$1"; }
fail() { printf '[FAIL] %s — %s\n' "$1" "${2:-}"; N_ECHECS=$((N_ECHECS + 1)); }

# B1 — gardien de parité d'arrondi : les deux copies concordent, demi vers le haut signé.
sortie=$(python3 "$SCR/banc-parite-ratio.py" 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$sortie" | grep -q 'cas-du-demi-vers-le-haut: PASS'; then
    pass "B1-parite $(printf '%s' "$sortie" | head -1)"
else
    fail "B1-parite" "rc=$rc sortie=$sortie"
fi

# B2 — chaînage de recette sur fixtures : extraire > paquet.json puis verifier rc 0.
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$ICI/fixtures" 900000001 \
    > "$TMP/paquet.json" 2> "$TMP/extr.err"; rc_extr=$?
python3 "$SCR/verifier_sortie_json.py" "$TMP/paquet.json" > "$TMP/verif.out" 2>&1; rc_verif=$?
if [ "$rc_extr" -eq 0 ] && [ "$rc_verif" -eq 0 ]; then
    pass "B2-chainage extraire rc0 + verifier rc0"
else
    fail "B2-chainage" "extr=$rc_extr verif=$rc_verif stderr=$(head -2 "$TMP/extr.err")"
fi

# B3 — assertions arithmétiques du paquet fixture : somme exacte, ratio présent,
#      limitation pin_hors_notice nommée (les fixtures ne sont pas le pull pinné).
assertions=$(python3 - "$TMP/paquet.json" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1], encoding="utf-8"))
ops = {c["computation"]["operation"]: c for c in doc.get("claims", []) if isinstance(c.get("computation"), dict)}
somme = ops.get("somme", {}).get("computation", {})
attends = []
if somme.get("result_cents") == 40000025 + 60000075:
    attends.append("somme=100000100 centimes")
else:
    attends.append("SOMME FAUSSE %r" % somme.get("result_cents"))
attends.append("ratio present" if "ratio" in ops else "RATIO ABSENT")
checks = {l.get("check") for l in doc.get("limitations", [])}
attends.append("pin_hors_notice nommé" if "pin_hors_notice" in checks else "PIN HORS NOTICE MUET")
statuts = {c.get("status") for c in doc.get("claims", [])}
conf = {c.get("confidence") for c in doc.get("claims", [])}
attends.append("statuts en suspens" if statuts <= {"undetermined"} and conf <= {"low"} else "STATUTS INATTENDUS %s %s" % (statuts, conf))
print("; ".join(attends))
PY
)
case "$assertions" in
    *FAUSSE*|*ABSENT*|*MUET*|*INATTENDUS*) fail "B3-assertions" "$assertions" ;;
    *) pass "B3-assertions $assertions" ;;
esac

# B4 — refus nommé : colonne attendue absente de organization.csv.
mkdir -p "$TMP/sans-colonne"
cp "$ICI/fixtures/project.csv" "$TMP/sans-colonne/"
{ head -1 "$ICI/fixtures/organization.csv" | tr ';' '\n' | grep -v '^shortName$' | paste -sd';' -; tail -n +2 "$ICI/fixtures/organization.csv"; } > "$TMP/sans-colonne/organization.csv"
stderr_b4=$(python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/sans-colonne" 900000001 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$stderr_b4" | grep -q 'REFUS.*shortName'; then
    pass "B4-refus-colonne-absente rc2 nommée"
else
    fail "B4-refus-colonne-absente" "rc=$rc stderr=$stderr_b4"
fi

# B5 — refus nommé : valeur hors forme de sa colonne (virgule sur netEcContribution, colonne au point).
mkdir -p "$TMP/virgule-interdite"
cp "$ICI/fixtures/project.csv" "$TMP/virgule-interdite/"
sed 's/400000\.25/400000,25/' "$ICI/fixtures/organization.csv" > "$TMP/virgule-interdite/organization.csv"
stderr_b5=$(python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/virgule-interdite" 900000001 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$stderr_b5" | grep -q 'REFUS.*netEcContribution'; then
    pass "B5-refus-forme-hors-ensemble rc2 nommée"
else
    fail "B5-refus-forme-hors-ensemble" "rc=$rc stderr=$stderr_b5"
fi

# B6 — comparateur, mode audit par défaut : un document contre lui-même = RAS rc 0.
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json" "$TMP/paquet.json" > "$TMP/cmp-ras.out" 2>&1; rc=$?
if [ "$rc" -eq 0 ] && grep -q '\[RAS\]' "$TMP/cmp-ras.out"; then
    pass "B6-comparateur-ras rc0"
else
    fail "B6-comparateur-ras" "rc=$rc sortie=$(head -3 "$TMP/cmp-ras.out")"
fi

# B7 — comparateur localise sans trancher : une valeur changée dans la copie B
#      = écart pointé au chemin exact, rc 1.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1], encoding="utf-8"))
for fait in doc["established_facts"]:
    if fait.get("value_cents") == 40000025:
        fait["value_cents"] = 40000026
        break
json.dump(doc, open(sys.argv[1] + ".faussee", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json" "$TMP/paquet.json.faussee" > "$TMP/cmp-ecart.out" 2>&1; rc=$?
if [ "$rc" -eq 1 ] && grep -q 'ÉCART.*value_cents' "$TMP/cmp-ecart.out"; then
    pass "B7-comparateur-localise-ecart rc1 pointé"
else
    fail "B7-comparateur-localise-ecart" "rc=$rc sortie=$(grep -m1 'ÉCART' "$TMP/cmp-ecart.out")"
fi

# B8 — table dorée de parité (renvoi de REFERENTIEL.json regles.ratio) :
#      le fichier tests/tableau-parite-ratio.json existe et ses cas concordent
#      avec la loi du cœur re-calculée ici même.
tableau=$(python3 - "$ICI/tableau-parite-ratio.json" <<'PY'
import json, math, os, sys
from fractions import Fraction
chemin = sys.argv[1]
if not os.path.isfile(chemin):
    print("TABLEAU ABSENT"); raise SystemExit
tab = json.load(open(chemin, encoding="utf-8"))
cas = tab.get("cas") or []
n_ok = n_ko = 0
divergences = 0
for entree in cas:
    x = Fraction(entree["num"], entree["den"])
    s = 1 if x > 0 else (-1 if x < 0 else 0)
    attendu = int(s * math.floor(abs(x) + Fraction(1, 2)))
    if entree["attendu"] == attendu:
        n_ok += 1
    else:
        n_ko += 1
    if round(x) != attendu:
        divergences += 1
if not cas:
    print("TABLEAU VIDE"); raise SystemExit
print("%d/%d cas concordants, %d divergences avec round Python" % (n_ok, len(cas), divergences))
raise SystemExit(0 if n_ko == 0 and divergences > 0 else 1)
PY
); rc=$?
if [ "$rc" -eq 0 ]; then pass "B8-tableau-dore $tableau"; else fail "B8-tableau-dore" "$tableau"; fi

# B9 — politique null de la notice : un partenaire au net vide → aucune somme rendue,
#      limitation part_vide_somme nommée, ratio toujours présent. (Grief bloquant du
#      premier rapport copilote GitHub du 01/01 : la somme des deux autres passait sans réserve.)
mkdir -p "$TMP/null-partenaire"
cp "$ICI/fixtures/project.csv" "$TMP/null-partenaire/"
sed 's/^900000001;ORG-B;2;Partenaire B;600000\.75;/900000001;ORG-B;2;Partenaire B;;/' \
    "$ICI/fixtures/organization.csv" > "$TMP/null-partenaire/organization.csv"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/null-partenaire" 900000001 \
    > "$TMP/paquet-null.json" 2>/dev/null; rc_extr=$?
python3 "$SCR/verifier_sortie_json.py" "$TMP/paquet-null.json" >/dev/null 2>&1; rc_verif=$?
b9=$(python3 - "$TMP/paquet-null.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
ops = [c.get("computation", {}).get("operation") for c in d.get("claims", [])]
checks = {l.get("check") for l in d.get("limitations", [])}
print(("SOMME PRESENTE MALGRE NULL; " if "somme" in ops else "") +
      ("PART_VIDE MUETTE; " if "part_vide_somme" not in checks else "") +
      ("RATIO PERDU; " if "ratio" not in ops else "") + "ok")
PY
)
if [ "$rc_extr" -eq 0 ] && [ "$rc_verif" -eq 0 ] && [ "$b9" = "ok" ]; then
    pass "B9-politique-null rc0/rc0, somme absente et nommée, ratio tenu"
else
    fail "B9-politique-null" "extr=$rc_extr verif=$rc_verif $b9"
fi

# B10 — partenaire unique : omission nommée, jamais silencieuse (second cas du même rapport).
mkdir -p "$TMP/seul-partenaire"
cp "$ICI/fixtures/project.csv" "$TMP/seul-partenaire/"
printf 'projectID;organisationID;order;shortName;netEcContribution;totalCost\n900000001;ORG-A;1;Partenaire A;400000.25;600000,50\n' \
    > "$TMP/seul-partenaire/organization.csv"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/seul-partenaire" 900000001 \
    > "$TMP/paquet-seul.json" 2>/dev/null; rc_extr=$?
b10=$(python3 - "$TMP/paquet-seul.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
ops = [c.get("computation", {}).get("operation") for c in d.get("claims", [])]
checks = {l.get("check") for l in d.get("limitations", [])}
print(("SOMME PRESENTE; " if "somme" in ops else "") +
      ("OMISSION MUETTE; " if "partenaire_unique_somme" not in checks else "") + "ok")
PY
)
if [ "$rc_extr" -eq 0 ] && [ "$b10" = "ok" ]; then
    pass "B10-partenaire-unique omission nommée"
else
    fail "B10-partenaire-unique" "extr=$rc_extr $b10"
fi

# B11 — titre déclaré dans la notice : le paquet porte le title du CSV, pas l'identifiant.
b11=$(python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
attendu = "Projet de test public des bancs du skill"
print("TITRE ABSENT (%r)" % d.get("projet") if d.get("projet") != attendu else "ok")
PY
)
if [ "$b11" = "ok" ]; then pass "B11-titre-declare au paquet"; else fail "B11-titre-declare" "$b11"; fi

# B12 — comparateur : deux claims de clés différentes = deux solos nommés, jamais appariés par rang.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
for c in d["claims"]:
    comp = c.get("computation")
    if isinstance(comp, dict) and comp.get("operation") == "ratio":
        comp["operands"] = list(reversed(comp["operands"]))
json.dump(d, open(sys.argv[1] + ".varie", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json" "$TMP/paquet.json.varie" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-solos.out" 2>&1; rc=$?
solo_a=$(grep -c '/claims/[0-9]* (dans A) : présente seulement dans A' "$TMP/cmp-solos.out")
solo_b=$(grep -c '/claims/[0-9]* (dans B) : présente seulement dans B' "$TMP/cmp-solos.out")
if [ "$rc" -eq 1 ] && [ "$solo_a" -ge 1 ] && [ "$solo_b" -ge 1 ]; then
    pass "B12-comparateur-solos-nommes rc1 ($solo_a+$solo_b pointés)"
else
    fail "B12-comparateur-solos-nommes" "rc=$rc soloA=$solo_a soloB=$solo_b $(grep -m2 'ÉCART' "$TMP/cmp-solos.out")"
fi

# B13 — montants positifs seuls (second passe copilote GitHub du 01/01) : un net au signe
#       moins est refusé en rc 2 nommé ; la mesure du 01/01 (0 negatif sur 393353 cellules
#       des deux pulls canoniques) est consignee dans REFERENTIEL.json regles.monnaie.signes.
mkdir -p "$TMP/negatif-interdit"
cp "$ICI/fixtures/project.csv" "$TMP/negatif-interdit/"
sed 's/^900000001;ORG-A;1;Partenaire A;400000\.25;/900000001;ORG-A;1;Partenaire A;-400000.25;/' \
    "$ICI/fixtures/organization.csv" > "$TMP/negatif-interdit/organization.csv"
stderr_b13=$(python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/negatif-interdit" 900000001 2>&1 >/dev/null); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$stderr_b13" | grep -q 'REFUS.*netEcContribution'; then
    pass "B13-refus-montant-negatif rc2 nommée"
else
    fail "B13-refus-montant-negatif" "rc=$rc stderr=$stderr_b13"
fi

# B14 — notice gouvernante (premier point du rapport Claude du 01/01, garde affinée par son
#       second contrôle) : computations_par_defaut vidé → refus rc 2 nommé ; encodage bidon →
#       refus rc 2 nommé ; la différence RETIRÉE → acceptée (rc 0, plus exigée que l'émission) ;
#       différence déclarée SANS regime_emission → refus rc 2 nommé.
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
tmp = sys.argv[2]
vide = json.loads(json.dumps(ref))
vide["computations_par_defaut"] = {}
json.dump(vide, open(tmp + "/notice-videe.json", "w", encoding="utf-8"), ensure_ascii=False)
bidon = json.loads(json.dumps(ref))
for profil in bidon["profils_sources"].values():
    profil["encodage"] = "bidon-8559"
json.dump(bidon, open(tmp + "/notice-bidon.json", "w", encoding="utf-8"), ensure_ascii=False)
sans_diff = json.loads(json.dumps(ref))
sans_diff["computations_par_defaut"]["cordis_h2020"] = [
    e for e in sans_diff["computations_par_defaut"]["cordis_h2020"] if e.get("operation") != "difference"]
json.dump(sans_diff, open(tmp + "/notice-sans-difference.json", "w", encoding="utf-8"), ensure_ascii=False)
muette = json.loads(json.dumps(ref))
for e in muette["computations_par_defaut"]["cordis_h2020"]:
    if e.get("operation") == "difference":
        e.pop("regime_emission", None)
json.dump(muette, open(tmp + "/notice-difference-muette.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
mkdir -p "$TMP/fixtures-bidon" && cp "$ICI/fixtures/project.csv" "$ICI/fixtures/organization.csv" "$TMP/fixtures-bidon/"
stderr_b14a=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-videe.json" "$TMP/fixtures-bidon" 900000001 2>&1 >/dev/null); rc_a=$?
stderr_b14b=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-bidon.json" "$TMP/fixtures-bidon" 900000001 2>&1 >/dev/null); rc_b=$?
python3 "$SCR/extraire_paquet.py" "$TMP/notice-sans-difference.json" "$TMP/fixtures-bidon" 900000001 >/dev/null 2>&1; rc_c=$?
stderr_b14d=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-difference-muette.json" "$TMP/fixtures-bidon" 900000001 2>&1 >/dev/null); rc_d=$?
if [ "$rc_a" -eq 2 ] && printf '%s' "$stderr_b14a" | grep -q 'REFUS.*computations_par_defaut' \
   && [ "$rc_b" -eq 2 ] && printf '%s' "$stderr_b14b" | grep -q 'REFUS.*encodage' \
   && [ "$rc_c" -eq 0 ] \
   && [ "$rc_d" -eq 2 ] && printf '%s' "$stderr_b14d" | grep -q 'REFUS.*regime_emission'; then
    pass "B14-notice-gouvernante quatre cas : videe refusee, bidon refuse, difference retiree acceptee, difference muette refusee"
else
    fail "B14-notice-gouvernante" "videe rc=$rc_a / bidon rc=$rc_b / sans-diff rc=$rc_c (attendu 0) / muette rc=$rc_d stderr=$stderr_b14d"
fi

# B15 — identifiants stables dans la source (deuxième point) : partenaires inversés dans le
#       CSV → mêmes ids de faits, AUCUN montant faux « différent » au comparateur.
python3 - "$ICI/fixtures/organization.csv" "$TMP/inverse" <<'PY'
import os, sys
src, dossier = sys.argv[1], sys.argv[2]
os.makedirs(dossier, exist_ok=True)
lignes = [l for l in open(src, encoding="utf-8").read().splitlines() if l]
with open(os.path.join(dossier, "organization.csv"), "w", encoding="utf-8") as f:
    f.write(lignes[0] + "\n" + lignes[2] + "\n" + lignes[1] + "\n")
PY
cp "$ICI/fixtures/project.csv" "$TMP/inverse/"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/inverse" 900000001 > "$TMP/paquet-inverse.json" 2>/dev/null; rc_i=$?
stabilite=$(python3 - "$TMP/paquet.json" "$TMP/paquet-inverse.json" <<'PY'
import json, sys
ids_a = sorted(f["id"] for f in json.load(open(sys.argv[1], encoding="utf-8"))["established_facts"])
ids_b = sorted(f["id"] for f in json.load(open(sys.argv[2], encoding="utf-8"))["established_facts"])
print("ok" if ids_a == ids_b else "IDS DEPLACEES %s vs %s" % (ids_a, ids_b))
PY
)
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json" "$TMP/paquet-inverse.json" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-inverse.out" 2>&1
faux_montants=$(grep -c 'value_cents' "$TMP/cmp-inverse.out")
if [ "$rc_i" -eq 0 ] && [ "$stabilite" = "ok" ] && [ "$faux_montants" -eq 0 ]; then
    pass "B15-identifiants-stables inversion sans faux montants"
else
    fail "B15-identifiants-stables" "rc=$rc_i stabilite=$stabilite faux_montants=$faux_montants"
fi

# B16 — lignes physiques réelles aux DEUX bornes (second contrôle Claude du 01/01 : la borne
#       seule donnait la dernière ligne là où le montant peut porter la première). Trois cas :
#       enregistrement étalé précédé d'un factice (lignes 3 à 5) ; géométrie exacte de l'essai
#       de Claude (projet cherché EN PREMIER, s'étalant des lignes 2 à 4) ; régression une
#       seule ligne (« ligne N » conservé).
mkdir -p "$TMP/multiligne" "$TMP/bornes" && cp "$ICI/fixtures/organization.csv" "$TMP/multiligne/" && cp "$ICI/fixtures/organization.csv" "$TMP/bornes/"
printf 'id;acronym;title;frameworkProgramme;ecMaxContribution;totalCost\n888888888;DUMMY;Projet factice anterior;H2020;1000;2000\n900000001;TE-PUBLIC;"Ligne un\nde titre\nligne trois";H2020;1000000,50;1500000,25\n' \
    > "$TMP/multiligne/project.csv"
printf 'id;acronym;title;frameworkProgramme;ecMaxContribution;totalCost\n900000001;TE-PUBLIC;"Ligne un\nde titre\nligne trois";H2020;1000000,50;1500000,25\n' \
    > "$TMP/bornes/project.csv"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/multiligne" 900000001 > "$TMP/paquet-multiligne.json" 2>/dev/null; rc_m=$?
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/bornes" 900000001 > "$TMP/paquet-bornes.json" 2>/dev/null; rc_b16b=$?
bornes=$(python3 - "$TMP/paquet-multiligne.json" "$TMP/paquet-bornes.json" "$TMP/paquet.json" <<'PY'
import json, re, sys
def locator_plafond(chemin):
    d = json.load(open(chemin, encoding="utf-8"))
    return next(f["evidence"]["locator"] for f in d["established_facts"] if f["id"] == "plafond:ecMaxContribution")
m1 = re.search(r"lignes (\d+) à (\d+)", locator_plafond(sys.argv[1]))
m2 = re.search(r"lignes (\d+) à (\d+)", locator_plafond(sys.argv[2]))
simple = ", ligne 2," in locator_plafond(sys.argv[3])
etats = []
etats.append("etalé=%s" % ("%s-%s" % (m1.group(1), m1.group(2)) if m1 else "?"))
etats.append("bornes=%s" % ("%s-%s" % (m2.group(1), m2.group(2)) if m2 else "?"))
etats.append("simple=%s" % ("ok" if simple else "CASSÉ : %s" % locator_plafond(sys.argv[3])))
ko = (not m1 or m1.groups() != ("3", "5")) or (not m2 or m2.groups() != ("2", "4")) or not simple
print(("KO " if ko else "ok ") + " | ".join(etats))
PY
)
if [ "$rc_m" -eq 0 ] && [ "$rc_b16b" -eq 0 ] && [ "${bornes:0:2}" = "ok" ]; then
    pass "B16-lignes-aux-deux-bornes $bornes"
else
    fail "B16-lignes-aux-deux-bornes" "rc=$rc_m/$rc_b16b $bornes"
fi

# B17 — prérequis Python nommé (cinquième point) : hashlib.file_digest absent → refus rc 2.
cat > "$TMP/hache-garde.py" <<'PYEOF'
import hashlib, importlib.util, sys
spec = importlib.util.spec_from_file_location("extraire", sys.argv[1])
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
del hashlib.file_digest
rc = mod.main([sys.argv[2], sys.argv[3], sys.argv[4]])
print("rc garde =", rc)
sys.exit(0 if rc == 2 else 1)
PYEOF
stderr_b17=$(python3 "$TMP/hache-garde.py" "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$ICI/fixtures" 900000001 2>&1); rc_17=$?
if [ "$rc_17" -eq 0 ] && printf '%s' "$stderr_b17" | grep -q 'REFUS.*file_digest'; then
    pass "B17-garde-python-311 refus nommé"
else
    fail "B17-garde-python-311" "rc=$rc_17 sortie=$stderr_b17"
fi

# B18 — alias de questions, DEUX JAMBES (point 2 du second tour GPT du 01/01) : l'orthographe
#       d'un champ déclaré alias est une différence de REPRÉSENTATION → comparaison RAS ; un vrai
#       contenu différent → écart nommé. Jambe a : mêmes textes sous « question visée » et
#       « question_visee », computation retirée pour forcer le repli sur les alias. Jambe b :
#       même document pairé, UN contenu réel changé côté B (valeur d'un fait établi).
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
texts = ["Le montant est-il conforme ?", "La part UE tient-elle dans le coût ?"]
for i, c in enumerate(d["claims"]):
    c.pop("computation", None)
    c["question visée"] = texts[i % len(texts)]
json.dump(d, open(sys.argv[1] + ".aliasA", "w", encoding="utf-8"), ensure_ascii=False)
b = json.loads(json.dumps(d))
for c in b["claims"]:
    c["question_visee"] = c.pop("question visée")
json.dump(b, open(sys.argv[1] + ".aliasB", "w", encoding="utf-8"), ensure_ascii=False)
c2 = json.loads(json.dumps(d))
for f in c2["established_facts"]:
    if isinstance(f.get("value_cents"), int):
        f["value_cents"] += 1
        break
json.dump(c2, open(sys.argv[1] + ".contenuB", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.aliasA" "$TMP/paquet.json.aliasB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-alias.out" 2>&1; rc_alias=$?
ras_alias=$(grep -c '^\[RAS\]' "$TMP/cmp-alias.out")
ecarts_alias=$(grep -c '^\[ÉCART' "$TMP/cmp-alias.out")
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json" "$TMP/paquet.json.contenuB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-contenu.out" 2>&1; rc_contenu=$?
ecarts_contenu=$(grep -c '^\[ÉCART' "$TMP/cmp-contenu.out")
if [ "$rc_alias" -eq 0 ] && [ "$ras_alias" -eq 1 ] && [ "$ecarts_alias" -eq 0 ] \
   && [ "$rc_contenu" -eq 1 ] && [ "$ecarts_contenu" -ge 1 ]; then
    pass "B18-alias-representation-vs-contenu alias=RAS / contenu=$ecarts_contenu écart(s) nommé(s)"
else
    fail "B18-alias-representation-vs-contenu" "alias rc=$rc_alias ras=$ras_alias ecarts=$ecarts_alias / contenu rc=$rc_contenu ecarts=$ecarts_contenu"
fi

# B19 — BOM sur les deux fichiers (point 1 du rapport GPT) : lecture utf-8-sig effective même
#       si la notice déclare utf-8 ; avertissement ET limitation symétriques aux deux fichiers.
mkdir -p "$TMP/bom" && { printf '\xef\xbb\xbf'; cat "$ICI/fixtures/project.csv"; } > "$TMP/bom/project.csv" && { printf '\xef\xbb\xbf'; cat "$ICI/fixtures/organization.csv"; } > "$TMP/bom/organization.csv"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/bom" 900000001 > "$TMP/paquet-bom.json" 2> "$TMP/bom-err.txt"; rc_bom=$?
python3 "$SCR/verifier_sortie_json.py" "$TMP/paquet-bom.json" >/dev/null 2>&1; rc_verif_bom=$?
avert_bom=$(grep -c 'AVERTISSEMENT.*BOM' "$TMP/bom-err.txt")
lim_bom=$(python3 - "$TMP/paquet-bom.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
print(sum(1 for l in d.get("limitations", []) if l.get("check") == "bom_detecte"))
PY
)
if [ "$rc_bom" -eq 0 ] && [ "$rc_verif_bom" -eq 0 ] && [ "$avert_bom" -eq 2 ] && [ "$lim_bom" -eq 2 ]; then
    pass "B19-bom-lu-en-utf8-sig-effectif rc0/rc0, 2 avertissements, 2 limitations"
else
    fail "B19-bom-lu-en-utf8-sig-effectif" "extr=$rc_bom verif=$rc_verif_bom averts=$avert_bom lims=$lim_bom stderr=$(head -1 "$TMP/bom-err.txt")"
fi

# B20 — aucun chemin local dans la provenance (point 3 du rapport GPT) : dossier passé en
#       chemin absolu → le paquet ne porte que son NOM ; les fichiers restent par sha+taille.
mkdir -p "$TMP/chemin-absolu" && cp "$ICI/fixtures/project.csv" "$ICI/fixtures/organization.csv" "$TMP/chemin-absolu/"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/chemin-absolu" 900000001 > "$TMP/paquet-chemin.json" 2>/dev/null; rc_ch=$?
dossier_b20=$(python3 - "$TMP/paquet-chemin.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
print(d["provenance"].get("dossier", "?"))
PY
)
case "$dossier_b20" in
    */*) fail "B20-provenance-sans-chemin-local" "rc=$rc_ch dossier=$dossier_b20 (contient un slash)" ;;
    *) if [ "$rc_ch" -eq 0 ] && [ "$dossier_b20" = "chemin-absolu" ]; then
           pass "B20-provenance-sans-chemin-local nom du seul dossier porté"
       else
           fail "B20-provenance-sans-chemin-local" "rc=$rc_ch dossier=$dossier_b20"
       fi ;;
esac

# B21 — révision de la notice lue et nommée (point 4 du rapport GPT) : la révision effective
#       du contenu voyage dans la provenance ; deux révisions distinctes se distinguent.
#       Découplée du littéral (revue GLM-5.4 01/01, point 4/maintenance) : la révision ATTENDUE
#       est lue dans la notice comparée, pas codée ici — la prochaine édition de la notice ne
#       casse plus un banc pour une bonne raison.
rev_attendue=$(python3 - "$RACINE/REFERENTIEL.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1], encoding="utf-8"))["meta"]["revision"])
PY
)
rev_reelle=$(python3 - "$TMP/paquet.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1], encoding="utf-8"))["provenance"].get("revision_notice"))
PY
)
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
ref["meta"]["revision"] = "9.9.9"
json.dump(ref, open(sys.argv[2] + "/notice-revision-999.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/extraire_paquet.py" "$TMP/notice-revision-999.json" "$ICI/fixtures" 900000001 > "$TMP/paquet-rev999.json" 2>/dev/null; rc_rev=$?
rev_999=$(python3 - "$TMP/paquet-rev999.json" <<'PY'
import json, sys
print(json.load(open(sys.argv[1], encoding="utf-8"))["provenance"].get("revision_notice"))
PY
)
if [ "$rc_rev" -eq 0 ] && [ "$rev_reelle" = "$rev_attendue" ] && [ "$rev_999" = "9.9.9" ]; then
    pass "B21-revision-de-la-notice lue et nommée ($rev_attendue puis $rev_999, attendu lue dans la notice)"
else
    fail "B21-revision-de-la-notice" "rc=$rc_rev reelle=$rev_reelle attendue(notice)=$rev_attendue / 999=$rev_999 attendu=9.9.9"
fi

# B22 — références des hypothèses normalisées par la carte d'appariement (point 1 du second
#       tour GPT) : le MÊME claim cité C1 d'un côté et C9 de l'autre → RAS ; les ids bruts ne
#       fabriquent plus de dissemblance entre rendus qui désignent le même porteur.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
somme_id = next(c["id"] for c in d["claims"]
                if isinstance(c.get("computation"), dict) and c["computation"]["operation"] == "somme")
a = json.loads(json.dumps(d))
b = json.loads(json.dumps(d))
for c in b["claims"]:
    if c.get("id") == somme_id:
        c["id"] = "C9"
# Les trois champs de référence portent chacun un id LOCAL du même claim : A cite C1 partout,
# B le cite C9 partout (extension demandee par le rapporteur au troisieme tour).
hyp = [{"hypothesis": "La somme des parts nettes retombe-t-elle sur le plafond ?", "claim_id": None,
        "arguments_for": [], "arguments_against": []}]
a["hypotheses"] = [dict(h, claim_id=somme_id, arguments_for=[somme_id]) for h in hyp]
b["hypotheses"] = [dict(h, claim_id="C9", arguments_for=["C9"]) for h in hyp]
json.dump(a, open(sys.argv[1] + ".hypA", "w", encoding="utf-8"), ensure_ascii=False)
json.dump(b, open(sys.argv[1] + ".hypB", "w", encoding="utf-8"), ensure_ascii=False)
print("A cite %s (claim_id + arguments_for), B cite C9 pour le meme claim semantique" % somme_id)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.hypA" "$TMP/paquet.json.hypB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-hyp.out" 2>&1; rc_hyp=$?
ras_hyp=$(grep -c '^\[RAS\]' "$TMP/cmp-hyp.out")
if [ "$rc_hyp" -eq 0 ] && [ "$ras_hyp" -eq 1 ]; then
    pass "B22-references-des-hypotheses C1=C9 sans dissemblance"
else
    fail "B22-references-des-hypotheses" "rc=$rc_hyp ras=$ras_hyp $(grep -m1 'ÉCART' "$TMP/cmp-hyp.out" | cut -c1-100)"
fi

# B23 — déclarations CONSOMMÉES par l'extracteur (remarque du second tour GPT) : la question et
#       le préfixe d'opérandes changés dans une copie de la notice doivent SORTIR dans le paquet.
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
for e in ref["computations_par_defaut"]["cordis_h2020"]:
    if e.get("cle") == "somme_nettes":
        e["question_visée"] = "Question consommee par le banc ?"
        e["operands_prefix"] = "xref:"
json.dump(ref, open(sys.argv[2] + "/notice-consommee.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/extraire_paquet.py" "$TMP/notice-consommee.json" "$ICI/fixtures" 900000001 \
    > "$TMP/paquet-consomme.json" 2>/dev/null; rc_conso=$?
consommation=$(python3 - "$TMP/paquet-consomme.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
q = any(c.get("question visée") == "Question consommee par le banc ?" for c in d["claims"])
p = any(str(f.get("id", "")).startswith("xref:") for f in d["established_facts"])
print("%s/%s" % ("ok" if q else "KO-question", "ok" if p else "KO-prefixe"))
PY
)
if [ "$rc_conso" -eq 0 ] && [ "$consommation" = "ok/ok" ]; then
    pass "B23-declarations-consommees question et prefixe viennent de la notice"
else
    fail "B23-declarations-consommees" "rc=$rc_conso $consommation"
fi

# B24 — étiquettes porteurs a cle ENTIERE (reserve du troisieme tour GPT, reproduite avant
#       correctif : ancien comparateur rc 0 en faux RAS). Deux claims aux cles longues au
#       prefixe commun au-dela de 60 caracteres ; hypotheses citant les memes arguments dans
#       un ordre permute → les etiquettes completes distinguent, l'ordre se compare, l'ecart
#       est nomme. La troncature n'a plus son office que dans les messages lisibles.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
prefixe = ("La part du plafond UE dans le cout total du projet etudie par ce rapport citoyen "
           "est-elle conforme aux regles declarees a la notice vivante du referentiel ")
def avec(args):
    x = json.loads(json.dumps(d))
    for cid, que in (("CL1", prefixe + "question A finale ?"), ("CL2", prefixe + "question B finale ?")):
        x["claims"].append({"id": cid, "label": "analyse", "status": "undetermined", "confidence": "low",
                            "text": "Lecture analytique.", "question visée": que})
    x["hypotheses"] = [{"hypothesis": "Même hypothèse", "claim_id": "CL1", "arguments_for": args}]
    return x
json.dump(avec(["CL1", "CL2"]), open(sys.argv[1] + ".ordA", "w", encoding="utf-8"), ensure_ascii=False)
json.dump(avec(["CL2", "CL1"]), open(sys.argv[1] + ".ordB", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.ordA" "$TMP/paquet.json.ordB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-ordre.out" 2>&1; rc_ordre=$?
ecarts_ordre=$(grep -c 'hypothèses liées' "$TMP/cmp-ordre.out")
if [ "$rc_ordre" -eq 1 ] && [ "$ecarts_ordre" -ge 1 ]; then
    pass "B24-etiquettes-cle-entiere permutation d'arguments detectee ($ecarts_ordre écart(s) nommé(s))"
else
    fail "B24-etiquettes-cle-entiere" "rc=$rc_ordre ecarts=$ecarts_ordre (attendu rc=1 et >=1 écart nommé)"
fi

# --- Lot v1.7.9 : bancs nés de la revue croisée coder+cyber du 01/01 -------------------
# Chaque banc garde UN correctif nommé (D4/D5/F1/F2/F3/F4/F7/F10), comme B13-B24 en
# gardaient un chacun. Fixture réelle : les mêmes fichiers que B2-B24.

# B25 — collision de canonisation, DOUBLON supprimé (revue croisée 01/01, D4) : un document
#       porte « question visée » ET sa variante d'alias « question_visee » à VALEUR EGALE →
#       la variante est un doublon de représentation, supprimée → comparaison RAS rc 0.
#       (Avant correctif : la variante gardait son nom et fabriquait une dissemblance.)
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
for c in d["claims"]:
    if "question visée" in c:
        c["question_visee"] = c["question visée"]   # doublon de représentation, valeur égale
json.dump(d, open(sys.argv[1] + ".collisionA", "w", encoding="utf-8"), ensure_ascii=False)
b = json.loads(json.dumps(d))
for c in b["claims"]:
    if "question visée" in c:
        c.pop("question visée")                      # A seul porteur de l'orthographe canonique
json.dump(b, open(sys.argv[1] + ".collisionB", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.collisionA" "$TMP/paquet.json.collisionB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-collision.out" 2>&1; rc_coll=$?
ras_coll=$(grep -c '^\[RAS\]' "$TMP/cmp-collision.out")
if [ "$rc_coll" -eq 0 ] && [ "$ras_coll" -ge 1 ]; then
    pass "B25-canonisation-doublon-supprime doublon de representation sans dissemblance"
else
    fail "B25-canonisation-doublon-supprime" "rc=$rc_coll ras=$ras_coll $(grep -m1 'ÉCART' "$TMP/cmp-collision.out" | cut -c1-90)"
fi

# B26 — même collision, valeur DIFFÉRENTE : la variante reste sous son nom et walk nomme
#       l'écart (deux contenus réels portés par deux orthographes alias) → rc 1 écart nommé.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
n = 0
for c in d["claims"]:
    if "question visée" in c and n < 2:
        c["question_visee"] = "Autre contenu reel porte par l'alias."
        n += 1
json.dump(d, open(sys.argv[1] + ".collideA", "w", encoding="utf-8"), ensure_ascii=False)
b = json.loads(json.dumps(d))
for c in b["claims"]:
    if "question visée" in c:
        c.pop("question visée")
json.dump(b, open(sys.argv[1] + ".collideB", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.collideA" "$TMP/paquet.json.collideB" "$RACINE/REFERENTIEL.json" \
    > "$TMP/cmp-collide.out" 2>&1; rc_colid=$?
ecarts_colid=$(grep -c '^\[ÉCART' "$TMP/cmp-collide.out")
if [ "$rc_colid" -eq 1 ] && [ "$ecarts_colid" -ge 1 ]; then
    pass "B26-canonisation-valeur-differente ecart nome ($ecarts_colid écart(s))"
else
    fail "B26-canonisation-valeur-differente" "rc=$rc_colid ecarts=$ecarts_colid"
fi

# B27 — colonne nette DECLARÉE consommée (F1) : la notice ne déclare plus netEcContribution
#       dans colonnes_a_extraire du profil organization → refus rc 2 nommé au lieu de chaque
#       part tomber en null silencieusement (limitation part_vide_somme).
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
p = ref["profils_sources"]["cordis_h2020_organization"]
p["colonnes_a_extraire"] = [c for c in p.get("colonnes_a_extraire", []) if c != "netEcContribution"]
json.dump(ref, open(sys.argv[2] + "/notice-sans-nette.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
stderr_b27=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-sans-nette.json" "$ICI/fixtures" 900000001 2>&1 >/dev/null); rc_27=$?
if [ "$rc_27" -eq 2 ] && printf '%s' "$stderr_b27" | grep -q 'REFUS.*ne declare plus\|REFUS.*ne déclare plus'; then
    pass "B27-colonne-nette-refusee-nee-pas-null rc2 nommée"
else
    fail "B27-colonne-nette-refusee-nee-pas-null" "rc=$rc_27 stderr=$(head -2 "$TMP/extr.err" 2>/dev/null) $stderr_b27"
fi

# B28 — cardinalité CONSOMMÉE (F2) : borne min portée par la notice (min 2) respectée sur
#       des fixtures à une seule ligne projet → refus rc 2 reprenant les bornes LUES.
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
ref["profils_sources"]["cordis_h2020_project"]["cardinalite_lignes_pour_cle"] = {"min": 2}
json.dump(ref, open(sys.argv[2] + "/notice-min2.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
stderr_b28=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-min2.json" "$ICI/fixtures" 900000001 2>&1 >/dev/null); rc_28=$?
if [ "$rc_28" -eq 2 ] && printf '%s' "$stderr_b28" | grep -q 'cardinalité notice'; then
    pass "B28-cardinalite-consomme borne notice reprise au refus"
else
    fail "B28-cardinalite-consomme" "rc=$rc_28 stderr=$stderr_b28"
fi

# B29 — TOCTOU nommé (F3) : le fichier change entre l'empreinte publiée et la lecture
#       (banc in-process comme B17 : lire_lignes truqué pour ajouter un octet avant de lire).
cat > "$TMP/toctou.py" <<'PYEOF'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("extraire", sys.argv[1])
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
original = mod.lire_lignes
_truque = []
def truque(chemin, *a, **k):
    if not _truque and chemin.endswith("project.csv"):
        with open(chemin, "ab") as f:
            f.write(b"\n")   # le fichier change APRES l'empreinte, AVANT la lecture effective
        _truque.append(True)
    return original(chemin, *a, **k)
mod.lire_lignes = truque
rc = mod.main([sys.argv[2], sys.argv[3], "900000001"])
print("rc toctou =", rc)
sys.exit(0 if rc == 2 else 1)
PYEOF
mkdir -p "$TMP/toctou-fx" && cp "$ICI/fixtures/project.csv" "$ICI/fixtures/organization.csv" "$TMP/toctou-fx/"
stderr_b29=$(python3 "$TMP/toctou.py" "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/toctou-fx" 2>&1); rc_29=$?
if [ "$rc_29" -eq 0 ] && printf '%s' "$stderr_b29" | grep -q 'TOCTOU nommé'; then
    pass "B29-toctou-nommed swap entre empreinte et lecture refuse"
else
    fail "B29-toctou-nommed" "rc=$rc_29 sortie=$stderr_b29"
fi

# B30 — chemin ancré (F4) : un `fichier` traversant de la notice (« ../piege.csv ») ne quitte
#       plus le dossier des exports → refus rc 2 nommé. Piège posé DANS le dossier parent du
#       jeu de fixtures : l'export reste valide, seule la déclaration traverse.
mkdir -p "$TMP/ancrage-parent/fx"
cp "$ICI/fixtures/project.csv" "$ICI/fixtures/organization.csv" "$TMP/ancrage-parent/fx/"
printf 'projectID;organisationID\n777777777;PIEGE\n' > "$TMP/ancrage-parent/piege.csv"
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
ref["profils_sources"]["cordis_h2020_organization"]["fichier"] = "../piege.csv"
json.dump(ref, open(sys.argv[2] + "/notice-traversante.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
stderr_b30=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-traversante.json" "$TMP/ancrage-parent/fx" 900000001 2>&1 >/dev/null); rc_30=$?
if [ "$rc_30" -eq 2 ] && printf '%s' "$stderr_b30" | grep -q 'sort du dossier'; then
    pass "B30-chemin-ancré traversant refuse rc2 nommée"
else
    fail "B30-chemin-ancré" "rc=$rc_30 stderr=$stderr_b30"
fi

# B31 — en-têtes DUPLIQUÉS refusés (F10) : organization.csv avec UNE SEPTIÈME colonne nommée
#       shortName (rien n'est retiré, donc aucune colonne attendue ne manque) → .index() ne
#       choisit plus la première occurrence en silence → rc 2 nommé.
mkdir -p "$TMP/dupliques" && cp "$ICI/fixtures/project.csv" "$TMP/dupliques/"
{ printf '%s;shortName\n' "$(head -1 "$ICI/fixtures/organization.csv")"; tail -n +2 "$ICI/fixtures/organization.csv"; } \
    > "$TMP/dupliques/organization.csv"
stderr_b31=$(python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/dupliques" 900000001 2>&1 >/dev/null); rc_31=$?
if [ "$rc_31" -eq 2 ] && printf '%s' "$stderr_b31" | grep -q 'PLUSIEURS FOIS'; then
    pass "B31-en-tete-duplique-refuse rc2 nommée"
else
    fail "B31-en-tete-duplique-refuse" "rc=$rc_31 stderr=$stderr_b31"
fi

# B32 — regex DÉCLARÉE consommée (D5) : la notice dévoie regex_point de netEcContribution
#       (neuf chiffres seuls) → la valeur fixture « 400000.25 » hors forme → rc 2 nommé.
#       Preuve que CE sont les regex de la notice qui gouvernent, pas celles du script.
python3 - "$RACINE/REFERENTIEL.json" "$TMP" <<'PY'
import json, sys
ref = json.load(open(sys.argv[1], encoding="utf-8"))
ref["colonnes"]["cordis_h2020_organization"]["netEcContribution"]["regex_point"] = "^[0-9]{9}$"
json.dump(ref, open(sys.argv[2] + "/notice-regex-devoyee.json", "w", encoding="utf-8"), ensure_ascii=False)
PY
stderr_b32=$(python3 "$SCR/extraire_paquet.py" "$TMP/notice-regex-devoyee.json" "$ICI/fixtures" 900000001 2>&1 >/dev/null); rc_32=$?
if [ "$rc_32" -eq 2 ] && printf '%s' "$stderr_b32" | grep -q 'REFUS.*netEcContribution'; then
    pass "B32-regex-de-la-notice-consommee regex devoyee refusee rc2"
else
    fail "B32-regex-de-la-notice-consommee" "rc=$rc_32 stderr=$stderr_b32"
fi

# B33 — profondeur JSON bornée (F7) : document imbriqué à 600 niveaux → refus NOME dans les
#       deux outils au lieu d'un RecursionError : verifier rc 2, comparer rc 2 [REFUS].
python3 - "$TMP/profond.json" <<'PY'
import json, sys
d = {}
cur = d
for _ in range(600):
    cur["a"] = {}
    cur = cur["a"]
json.dump(d, open(sys.argv[1], "w", encoding="utf-8"))
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/profond.json" > "$TMP/verif-prof.out" 2>&1; rc_prof_v=$?
python3 "$SCR/comparer_sorties_json.py" "$TMP/profond.json" "$TMP/paquet.json" > "$TMP/cmp-prof.out" 2>&1; rc_prof_c=$?
grep_prof_v=$(grep -c 'profondeur' "$TMP/verif-prof.out")
grep_prof_c=$(grep -c 'profondeur\|REFUS' "$TMP/cmp-prof.out")
if [ "$rc_prof_v" -eq 2 ] && [ "$grep_prof_v" -ge 1 ] && [ "$rc_prof_c" -eq 2 ] && [ "$grep_prof_c" -ge 1 ]; then
    pass "B33-profondeur-bornee verifier rc2 + comparer rc2 nommes"
else
    fail "B33-profondeur-bornee" "verif rc=$rc_prof_v ($grep_prof_v) / cmp rc=$rc_prof_c ($grep_prof_c)"
fi

# --- Lot v1.7.10 : bancs nés de la revue GLM-5.4 sur la tête publique 51bca8f -----------

# B34 — ignore_paths alimenté (GLM point 1.1) : deux extractions du MÊME projet à des
#       secondes d'écart → rc 0. Avant correctif : faux écart systématique sur
#       /provenance/date_extraction_utc (le cas d'usage normal du comparateur).
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$ICI/fixtures" 900000001 \
    > "$TMP/paquet-b34a.json" 2>/dev/null; sleep 2
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$ICI/fixtures" 900000001 \
    > "$TMP/paquet-b34b.json" 2>/dev/null
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet-b34a.json" "$TMP/paquet-b34b.json" \
    "$RACINE/REFERENTIEL.json" > "$TMP/cmp-b34.out" 2>&1; rc_34=$?
ras_34=$(grep -c '^\[RAS\]' "$TMP/cmp-b34.out")
e34=$(grep -m1 'date_extraction' "$TMP/cmp-b34.out")
if [ "$rc_34" -eq 0 ] && [ "$ras_34" -ge 1 ]; then
    pass "B34-deux-extractions-decalees rc0 horodatage ignore par la notice"
else
    fail "B34-deux-extractions-decalees" "rc=$rc_34 ras=$ras_34 $e34"
fi

# B35 — ids de CLAIMS dupliqués refusés (GLM point 1.3) : même contrôle que les faits ;
#       avant correctif, mapa_* gardait silencieusement le dernier → RAS trompeur.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
dup = dict(d["claims"][0])          # copie du premier claim porteur d'id
dup["question visée"] = "Question différente sous le MÊME id."
d["claims"].append(dup)
json.dump(d, open(sys.argv[1] + ".cdup", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.cdup" "$TMP/paquet.json.cdup" \
    > "$TMP/cmp-b35.out" 2>&1; rc_35=$?
if [ "$rc_35" -eq 2 ] && grep -q 'ids de claims dupliqués' "$TMP/cmp-b35.out"; then
    pass "B35-claims-dupliques-refuses rc2 nomme"
else
    fail "B35-claims-dupliques-refuses" "rc=$rc_35 sortie=$(head -2 "$TMP/cmp-b35.out")"
fi

# B36 — DEUX variantes d'alias SANS forme canonique (GLM point 1.4, reproduit ici en
#       importlib avant correctif) : « question_visee » et « question » coexistant sans
#       « question visée » ne fusionnent plus en silence — valeur différente → écart nommé.
python3 - "$TMP/paquet.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
c = d["claims"][0]
c.pop("question visée", None)                    # on retire la canonique
c["question_visee"] = c.get("question", "variante un")   # variante 1 sous alias
c["question"] = "Variante deux, contenu reel different."  # variante 2
json.dump(d, open(sys.argv[1] + ".sanscanonA", "w", encoding="utf-8"), ensure_ascii=False)
b = json.loads(json.dumps(d))
b["claims"][0].pop("question_visee", None)       # B ne porte que la seconde variante
json.dump(b, open(sys.argv[1] + ".sanscanonB", "w", encoding="utf-8"), ensure_ascii=False)
PY
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet.json.sanscanonA" "$TMP/paquet.json.sanscanonB" \
    "$RACINE/REFERENTIEL.json" > "$TMP/cmp-b36.out" 2>&1; rc_36=$?
ecarts_36=$(grep -c '^\[ÉCART' "$TMP/cmp-b36.out")
if [ "$rc_36" -eq 1 ] && [ "$ecarts_36" -ge 1 ]; then
    pass "B36-variantes-sans-canonique ecart nome ($ecarts_36 écart(s))"
else
    fail "B36-variantes-sans-canonique" "rc=$rc_36 ecarts=$ecarts_36 sortie=$(head -3 "$TMP/cmp-b36.out")"
fi

# B37 — libellé RETIRÉ du voile audit (GLM point 1.6) : le nom du partenaire est un fait
#       établi ; deux paquets à partenaires différents divergent maintenant EN MODE AUDIT.
mkdir -p "$TMP/libelle-a" "$TMP/libelle-b"
cp "$ICI/fixtures/project.csv" "$TMP/libelle-a/" && cp "$ICI/fixtures/project.csv" "$TMP/libelle-b/"
cp "$ICI/fixtures/organization.csv" "$TMP/libelle-a/"
sed 's/^900000001;ORG-A;1;Partenaire A;/900000001;ORG-A;1;Autre Organisme;/; s/^900000001;ORG-B;2;Partenaire B;/900000001;ORG-B;2;Deuxieme Partenaire;/' \
    "$ICI/fixtures/organization.csv" > "$TMP/libelle-b/organization.csv"
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/libelle-a" 900000001 \
    > "$TMP/paquet-lib-a.json" 2>/dev/null
python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$TMP/libelle-b" 900000001 \
    > "$TMP/paquet-lib-b.json" 2>/dev/null
python3 "$SCR/comparer_sorties_json.py" "$TMP/paquet-lib-a.json" "$TMP/paquet-lib-b.json" \
    "$RACINE/REFERENTIEL.json" > "$TMP/cmp-b37.out" 2>&1; rc_37=$?
lib_37=$(grep -c 'libellé' "$TMP/cmp-b37.out")
if [ "$rc_37" -eq 1 ] && [ "$lib_37" -ge 1 ]; then
    pass "B37-libelle-non-voile nom du partenaire compare en audit ($lib_37 mention(s))"
else
    fail "B37-libelle-non-voile" "rc=$rc_37 libelle=$lib_37 sortie=$(head -3 "$TMP/cmp-b37.out")"
fi

# B38 — refus nommé sur entrées illisibles (GLM point 1.2) : utf-8 invalide dans le
#       vérificateur → rc 2 nommé au lieu d'une traceback brute ; et --budget-chars avec
#       un « ² » → refus nommé (isdigit passait, int échouait).
printf '{"claims": [{"id": "C1", "\xff\xfe label cassé"}]}\n' > "$TMP/invalide.json"
python3 "$SCR/verifier_sortie_json.py" "$TMP/invalide.json" > "$TMP/verif-b38.out" 2>&1; rc_38v=$?
stderr_b38b=$(python3 "$SCR/extraire_paquet.py" "$RACINE/REFERENTIEL.json" "$ICI/fixtures" 900000001 --budget-chars "²" 2>&1 >/dev/null); rc_38b=$?
if [ "$rc_38v" -eq 2 ] && grep -q 'ECART.*lecture\|ECART.*illisibles' "$TMP/verif-b38.out" \
   && [ "$rc_38b" -eq 2 ] && printf '%s' "$stderr_b38b" | grep -q 'REFUS.*--budget-chars'; then
    pass "B38-refus-nommes-illisible utf8 verifier rc2 + budget-chars refuse rc2"
else
    fail "B38-refus-nommes-illisible" "verif rc=$rc_38v / budget rc=$rc_38b stderr=$stderr_b38b"
fi

# B39 — état zéro-parole (v1.7.11) : claims[] absent ou vide = état NAMED qui passe rc 0
#       (la notice extracteur déclare zéro parole sans oracle citée), mais la porte reste
#       dure : hypothèse visant un claim inexistant = écart rc 1 nommé.
python3 - "$TMP/zero-a.json" "$TMP/zero-b.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 10, "evidence": {"source_id": "S1", "locator": "ligne 1"}}]
json.dump({"established_facts": faits}, open(sys.argv[1], "w"))                       # claims absent
json.dump({"established_facts": faits, "claims": [],
           "hypotheses": [{"id": "H1", "claim_id": "C9"}]}, open(sys.argv[2], "w"))   # hypothèse orpheline
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/zero-a.json" > "$TMP/verif-b39a.out" 2>&1; rc_39a=$?
python3 "$SCR/verifier_sortie_json.py" "$TMP/zero-b.json" > "$TMP/verif-b39b.out" 2>&1; rc_39b=$?
if [ "$rc_39a" -eq 0 ] && grep -q 'zéro parole' "$TMP/verif-b39a.out" \
   && [ "$rc_39b" -eq 1 ] && grep -q 'claim_id' "$TMP/verif-b39b.out"; then
    pass "B39-zero-parole absent-passe-nomme + hypothese-orpheline-ecart"
else
    fail "B39-zero-parole" "a rc=$rc_39a b rc=$rc_39b a=$(head -2 \"$TMP/verif-b39a.out\") b=$(head -2 \"$TMP/verif-b39b.out\")"
fi

# B40 — typage strict des listes (v1.7.12, rapport copilote du 02/01/2027 relayé par Fabrice) :
#       claims/hypotheses/limitations présents mais non-liste = défauts nommés rc 1 au
#       vérificateur ; au comparateur, une structure mal typée contre une géométrie saine vide
#       donne écart nommé — plus jamais d'équivalence silencieuse {} ≡ [] ni de faux RAS.
python3 - "$TMP/type-a.json" "$TMP/type-b.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 10, "evidence": {"source_id": "S1", "locator": "ligne 1"}}]
json.dump({"established_facts": faits, "claims": {}, "hypotheses": "x",
           "limitations": 42}, open(sys.argv[1], "w"))                   # trois types mal formés
json.dump({"established_facts": faits, "claims": [],
           "hypotheses": [], "limitations": []}, open(sys.argv[2], "w"))  # géométrie saine vide
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/type-a.json" > "$TMP/verif-b40a.out" 2>&1; rc_40a=$?
python3 "$SCR/comparer_sorties_json.py" "$TMP/type-a.json" "$TMP/type-b.json" > "$TMP/cmp-b40.out" 2>&1; rc_40b=$?
if [ "$rc_40a" -eq 1 ] && grep -q 'type attendu liste' "$TMP/verif-b40a.out" \
   && [ "$rc_40b" -ne 0 ] && grep -q 'attendu liste' "$TMP/cmp-b40.out"; then
    pass "B40-typage-strict defauts-nommes verif+comparateur"
else
    fail "B40-typage-strict" "verif rc=$rc_40a cmp rc=$rc_40b a=$(head -2 \"$TMP/verif-b40a.out\") b=$(head -2 \"$TMP/cmp-b40.out\")"
fi

# B41 — null explicite non confondu avec absence (v1.8.3, second retour copilote relayé par Fabrice) :
#       claims/hypotheses/limitations à null = défauts nommés NoneType au vérificateur et écart nommé
#       au comparateur contre une géométrie saine vide ; faux RAS null ≡ [] reproduit AVANT correctif.
python3 - "$TMP/null-a.json" "$TMP/null-b.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 10, "evidence": {"source_id": "S1", "locator": "ligne 1"}}]
json.dump({"established_facts": faits, "claims": None, "hypotheses": None,
           "limitations": None}, open(sys.argv[1], "w"))
json.dump({"established_facts": faits, "claims": [], "hypotheses": [],
           "limitations": []}, open(sys.argv[2], "w"))
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/null-a.json" > "$TMP/verif-b41a.out" 2>&1; rc_41a=$?
python3 "$SCR/comparer_sorties_json.py" "$TMP/null-a.json" "$TMP/null-b.json" > "$TMP/cmp-b41.out" 2>&1; rc_41b=$?
if [ "$rc_41a" -eq 1 ] && grep -q 'NoneType' "$TMP/verif-b41a.out" \
   && [ "$rc_41b" -ne 0 ] && grep -q 'attendu liste' "$TMP/cmp-b41.out"; then
    pass "B41-null-explicite defauts-nommes verif+comparateur"
else
    fail "B41-null-explicite" "verif rc=$rc_41a cmp rc=$rc_41b a=$(head -2 \"$TMP/verif-b41a.out\") b=$(head -2 \"$TMP/cmp-b41.out\")"
fi

# B42 — type inattendu au lieu de texte : refus nommé rc 2 (v1.8.5, premier retour Claude
#       relayé par Fabrice sur la tête v1.8.4) : label à une liste = TypeError brut rc 1
#       avant correctif (reproduit, journal E-repro-claude-v184.log) ; depuis, filet global
#       try/except TypeError → [ECART] structure nommé rc 2, convention B38 élargie.
python3 - "$TMP/type-a.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 10, "evidence": {"source_id": "S1", "locator": "ligne 1"}}]
json.dump({"established_facts": faits,
           "claims": [{"id": "C1", "label": ["x"], "status": "confirmed", "confidence": "low",
                       "question visée": "probe B42", "text": "t",
                       "evidence": {"source_id": "S1", "locator": "l"},
                       "computation": {"operation": "somme", "operands": ["F1"], "result_cents": 10}}]},
          open(sys.argv[1], "w"))
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/type-a.json" > "$TMP/verif-b42.out" 2>&1; rc_42=$?
if [ "$rc_42" -eq 2 ] && grep -q 'type inattendu' "$TMP/verif-b42.out"; then
    pass "B42-type-inattendu refus-nomme-rc2"
else
    fail "B42-type-inattendu" "rc=$rc_42 sortie=$(head -2 \"$TMP/verif-b42.out\")"
fi

# B43 — claim étiqueté calculation SANS bloc computation : le bilan doit nommer les calculs
#       non vérifiés (v1.8.5, même retour) ; computation retirée à un claim sain = RAS muet
#       reproduit AVANT correctif (sonde 3b du tri), depuis « N calcul(s) non vérifié(s) »
#       au bilan. rc reste 0 : computation est documenté facultatif — on éclaire, on ne durcit pas.
python3 - "$TMP/paquet-b43.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 90000025, "evidence": {"source_id": "S1", "locator": "ligne 1"}},
         {"id": "F2", "value_cents": 60000075, "evidence": {"source_id": "S2", "locator": "ligne 2"}}]
json.dump({"established_facts": faits,
           "claims": [{"id": "C1", "label": "calculation", "status": "confirmed", "confidence": "high",
                       "question visée": "total des deux montants", "text": "900000,25 + 600000,75 = 999,00 EUR",
                       "evidence": {"source_id": "S1", "locator": "l"}}]},
          open(sys.argv[1], "w"))
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/paquet-b43.json" > "$TMP/verif-b43.out" 2>&1; rc_43=$?
if [ "$rc_43" -eq 0 ] && grep -q 'non vérifié' "$TMP/verif-b43.out" \
   && ! grep -q '\. ;' "$TMP/verif-b43.out"; then
    pass "B43-calcul-sans-bloc bilan-nomme"
else
    fail "B43-calcul-sans-bloc" "rc=$rc_43 sortie=$(tail -2 \"$TMP/verif-b43.out\")"
fi

# B44 — preuve torde refusée nommée (v1.8.6, second retour Claude relayé par Fabrice sur
#       la tête v1.8.5) : {"source_id": true, "locator": " "} était acceptée en silence
#       aux trois sites (tests de vérité simple) ; reproduit AVANT correctif (sonde
#       E-repro-claude2-v185.log), depuis deux textes non vides après strip() exigés.
#       Forme objet ET liste jouées dans le même banc ; trois défauts attendus au minimum.
python3 - "$TMP/evidence-torde.json" <<'PY'
import json, sys
faits = [{"id": "F1", "value_cents": 10, "evidence": {"source_id": True, "locator": " "}},
         {"id": "F2", "value_cents": 20, "evidence": {"source_id": "S2", "locator": "ligne 2"}}]
json.dump({"established_facts": faits,
           "claims": [
               {"id": "C1", "label": "fact", "status": "confirmed", "confidence": "low",
                "question visée": "probe B44", "text": "t",
                "evidence": {"source_id": True, "locator": " "}},
               {"id": "C2", "label": "fact", "status": "confirmed", "confidence": "low",
                "question visée": "probe B44 bis", "text": "t",
                "evidence": [{"source_id": "S2", "locator": "ok"}, {"source_id": 7, "locator": " "}]}]},
          open(sys.argv[1], "w"))
PY
python3 "$SCR/verifier_sortie_json.py" "$TMP/evidence-torde.json" > "$TMP/verif-b44.out" 2>&1; rc_44=$?
if [ "$rc_44" -eq 1 ] && grep -q 'deux textes non vides' "$TMP/verif-b44.out" \
   && [ "$(grep -c 'ECART.*evidence' "$TMP/verif-b44.out")" -ge 3 ]; then
    pass "B44-preuve-torde refusee-nommee objets+liste"
else
    fail "B44-preuve-torde" "rc=$rc_44 nb=$(grep -c evidence \"$TMP/verif-b44.out\") sortie=$(head -3 \"$TMP/verif-b44.out\")"
fi

echo "---"
if [ "$N_ECHECS" -eq 0 ]; then
    echo "BILAN : tous les bancs publics passent."
    exit 0
fi
echo "BILAN : $N_ECHECS banc(s) en échec."
exit 1