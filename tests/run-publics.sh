#!/usr/bin/env bash
# run-publics.sh — bancs publics du skill transparence-europe-vigilance.
# Formalise les bancs du 31/12 soir (spécimens réels UPWAVE 691799 et MY-FI 101000719,
# pièces de mesure restées côté mainteneur) avec des fixtures SYNTHETIQUES autoporteurs : rien ne dépend des chemins de la maison,
# le dossier tests/ voyage tel quel dans une publication.
# Usage : bash tests/run-publics.sh   (depuis la racine du skill ou ailleurs)
# Codes : 0 si tous les bancs passent, 1 sinon. Stdlib Python seule, sub-seconde.
# DEC-0025 : ajout pur (ne remplace rien) ; vitesse rapide.
set -u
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

echo "---"
if [ "$N_ECHECS" -eq 0 ]; then
    echo "BILAN : tous les bancs publics passent."
    exit 0
fi
echo "BILAN : $N_ECHECS banc(s) en échec."
exit 1