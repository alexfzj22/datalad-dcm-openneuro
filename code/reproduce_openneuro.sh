#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"

MODE="${1:---pilot}"

case "$MODE" in
    --pilot)
        COUNT=1
        ;;
    --from-scratch)
        COUNT=20
        ;;
    *)
        echo "Usage: $0 [--pilot|--from-scratch]" >&2
        exit 2
        ;;
esac

: "${MATLAB_CMD:?Set MATLAB_CMD}"
: "${SPM12_PATH:?Set SPM12_PATH}"

for cmd in git datalad git-annex python3; do
    command -v "$cmd" >/dev/null || {
        echo "Missing dependency: $cmd" >&2
        exit 1
    }
done

test -x "$MATLAB_CMD"
test -d "$SPM12_PATH"

for ds in bolds dcm peb openneuro; do
    git -C "$ds" rev-parse --is-inside-work-tree \
        >/dev/null
done

EXPECTED_SOURCE="7e9cc1bbc825b34ca315f37d4ed8a6d06686f842"

test "$(git -C openneuro rev-parse HEAD)" = \
    "$EXPECTED_SOURCE" || {
    echo "Unexpected OpenNeuro revision" >&2
    exit 1
}

# Ensure no uncommitted changes will be overwritten.
for ds in . bolds dcm peb openneuro; do
    if [[ -n "$(git -C "$ds" status --porcelain)" ]]; then
        echo "Dirty working tree: $ds" >&2
        exit 1
    fi
done

export OPENNEURO_DS="$ROOT/openneuro"

REPORT_DIR="${OPENNEURO_REPORT_DIR:-${ROOT}/../openneuro-reproduction-reports}"
mkdir -p "$REPORT_DIR"

STAMP="$(date +%Y%m%d_%H%M%S)"
REPORT="$REPORT_DIR/reproduction_${MODE#--}_${STAMP}.txt"

# Never reuse a previous execution branch.
BRANCH="reproduce-${MODE#--}-${STAMP}"

for ds in bolds dcm peb; do
    if git -C "$ds" show-ref --verify --quiet \
        "refs/heads/$BRANCH"; then
        echo "Branch already exists in $ds: $BRANCH" >&2
        exit 1
    fi
done

echo "OpenNeuro reproducibility workflow" | tee "$REPORT"
echo "Mode: $MODE" | tee -a "$REPORT"
echo "Date: $(date -u)" | tee -a "$REPORT"
echo "OpenNeuro: $EXPECTED_SOURCE" | tee -a "$REPORT"

# Save reference matrices outside the DataLad datasets.
REF_DIR="$REPORT_DIR/reference_${STAMP}"
mkdir -p "$REF_DIR/bolds" "$REF_DIR/dcm" "$REF_DIR/peb"

# Reference source for local verification.
# Must point to a different, validated repository.
# Bundled, Git-tracked reference package.
REFERENCE_ROOT="${OPENNEURO_REFERENCE_ROOT:-$ROOT/reference}"

REFERENCE_ROOT="$(cd "$REFERENCE_ROOT" && pwd -P)"

test -d "$REFERENCE_ROOT/bolds"
test -d "$REFERENCE_ROOT/dcm"
test -d "$REFERENCE_ROOT/peb"

save_reference() {
    local source="$1"
    local destination="$2"
    local relative="${destination#"$REF_DIR"/}"
    local reference="$REFERENCE_ROOT/$relative"

    if [[ ! -f "$reference" ]]; then
        echo "ERROR: Missing reference: $reference" >&2
        exit 1
    fi

    cp -L "$reference" "$destination"
}


for n in $(seq 1 "$COUNT"); do
    printf -v sub 'sub-%04d' "$n"

    save_reference \
        "bolds/results/bold_signals/${sub}_emdn_bold_signals_mni.csv" \
        "$REF_DIR/bolds/${sub}.csv"

    save_reference \
        "dcm/dcm_output/dcm_matrices/spDCM_${sub}_emdn_Amatrix.csv" \
        "$REF_DIR/dcm/${sub}.csv"
done

if [[ "$MODE" == "--from-scratch" ]]; then
    save_reference \
        "peb/peb_results/emdn/bma_A_emdn_Intercept.csv" \
        "$REF_DIR/peb/onegroup.csv"

    for effect in Age Intercept Sex; do
        save_reference \
            "peb/peb_results/emdn_openneuro17/bma_A_emdn_${effect}.csv" \
            "$REF_DIR/peb/${effect}.csv"
    done
fi

# Create new branches in the analysis subdatasets.
for ds in bolds dcm peb; do
    git -C "$ds" switch -c "$BRANCH"
done

echo "Execution branch: $BRANCH" | tee -a "$REPORT"

# ---------------------------------------------------------
# MODULE 1: BOLD EXTRACTION
# ---------------------------------------------------------

for n in $(seq 1 "$COUNT"); do
    printf -v sub 'sub-%04d' "$n"
    echo "=== BOLD extraction: $sub ==="

    stem="results/bold_signals/${sub}_emdn_bold_signals_mni"

    (
        cd "$ROOT/bolds"

        datalad run \
            -m "Reproduce OpenNeuro BOLD: $sub" \
            --explicit \
            -i code \
            -o "${stem}.mat" \
            -o "${stem}.csv" \
            -o "${stem}.json" \
            -o "${stem}_openneuro_provenance.txt" \
            -- \
            bash code/participant_job_openneuro "$sub"
    )
done

BOLDS_COMMIT="$(git -C bolds rev-parse HEAD)"
echo "BOLD module: $BOLDS_COMMIT" | tee -a "$REPORT"

# ---------------------------------------------------------
# MODULE 2: SPECTRAL DCM
# ---------------------------------------------------------

for n in $(seq 1 "$COUNT"); do
    printf -v sub 'sub-%04d' "$n"
    echo "=== Spectral DCM: $sub ==="

    stem="spDCM_${sub}_emdn"

    (
        cd "$ROOT/dcm"

        datalad run \
            -m "Reproduce OpenNeuro DCM: $sub" \
            --explicit \
            -i code \
            -o "dcm_output/dcm_models/${stem}_model.mat" \
            -o "dcm_output/dcm_models/${stem}_model.json" \
            -o "dcm_output/dcm_matrices/${stem}_Amatrix.csv" \
            -o "dcm_output/dcm_models/${stem}_input_provenance.txt" \
            -- \
            bash code/participant_job_openneuro "$sub"
    )
done

DCM_COMMIT="$(git -C dcm rev-parse HEAD)"
echo "DCM module: $DCM_COMMIT" | tee -a "$REPORT"

# ---------------------------------------------------------
# MODULE 3: GROUP PEB
# Only run after all 20 DCM models have been recomputed.
# ---------------------------------------------------------

if [[ "$MODE" == "--from-scratch" ]]; then

    echo "=== One-group PEB: 20 participants ==="

    (
        cd "$ROOT/peb"

        datalad run \
            -m "Reproduce OpenNeuro one-group PEB" \
            --explicit \
            -i code \
            -o peb_results/emdn/PEB_onegroup_results_emdn.mat \
            -o peb_results/emdn/bma_A_emdn_Intercept.csv \
            -o peb_results/emdn/PEB_openneuro20_input_provenance.txt \
            -- \
            bash code/run_peb_openneuro.sh
    )

    echo "=== Age/sex PEB: 17 participants ==="

    PEB_ARGS=(
        -m "Reproduce OpenNeuro age-sex PEB"
        --explicit
        -i code
        -o peb_results/emdn_openneuro17/PEB_group_results_emdn.mat
    )

    for prefix in bma_A bma_PP_A peb_A; do
        for effect in Age Intercept Sex; do
            PEB_ARGS+=(
                -o "peb_results/emdn_openneuro17/${prefix}_emdn_${effect}.csv"
            )
        done
    done

    PEB_ARGS+=(
        -o peb_results/emdn_openneuro17/PEB_openneuro17_input_provenance.txt
    )

    (
        cd "$ROOT/peb"

        datalad run \
            "${PEB_ARGS[@]}" \
            -- \
            bash code/run_peb_covariates_openneuro.sh
    )
fi

# ---------------------------------------------------------
# NUMERICAL VERIFICATION
# ---------------------------------------------------------

python3 - "$ROOT" "$REF_DIR" "$COUNT" "$REPORT" <<'PY'
import csv
import math
import sys
from pathlib import Path

root = Path(sys.argv[1])
refs = Path(sys.argv[2])
count = int(sys.argv[3])
report = Path(sys.argv[4])

def read_matrix(path, rows, cols):
    with path.open(newline="") as f:
        matrix = [
            [float(v) for v in row]
            for row in csv.reader(f)
        ]

    assert len(matrix) == rows, (path, len(matrix))
    assert all(len(row) == cols for row in matrix), path
    assert all(math.isfinite(v) for row in matrix for v in row), path
    return matrix

def check(path, reference, rows, cols):
    actual = read_matrix(path, rows, cols)

    if not reference.is_file():
        raise FileNotFoundError(
            f"Required reference unavailable: {reference}"
        )

    expected = read_matrix(reference, rows, cols)
    difference = max(
        abs(a - b)
        for row_a, row_b in zip(actual, expected)
        for a, b in zip(row_a, row_b)
    )

    return f"max_absolute_difference={difference:.12g}"

results = []

for n in range(1, count + 1):
    sub = f"sub-{n:04d}"

    b = root / "bolds/results/bold_signals" / (
        f"{sub}_emdn_bold_signals_mni.csv"
    )
    d = root / "dcm/dcm_output/dcm_matrices" / (
        f"spDCM_{sub}_emdn_Amatrix.csv"
    )

    results.append(
        f"BOLD {sub}: {check(b, refs/'bolds'/f'{sub}.csv', 480, 6)}"
    )
    results.append(
        f"DCM {sub}: {check(d, refs/'dcm'/f'{sub}.csv', 6, 6)}"
    )

if count == 20:
    base = root / "peb/peb_results"

    results.append(
        "PEB one-group: " +
        check(
            base/"emdn/bma_A_emdn_Intercept.csv",
            refs/"peb/onegroup.csv",
            6, 6
        )
    )

    for effect in ("Age", "Intercept", "Sex"):
        results.append(
            f"PEB {effect}: " +
            check(
                base/f"emdn_openneuro17/bma_A_emdn_{effect}.csv",
                refs/f"peb/{effect}.csv",
                6, 6
            )
        )

with report.open("a", encoding="utf-8") as f:
    f.write("\nNumerical verification\n")
    for result in results:
        print(result)
        f.write(result + "\n")

print(f"\nReport: {report}")
PY

echo "PEB module: $(git -C peb rev-parse HEAD)" \
    | tee -a "$REPORT"

echo "SUCCESS: workflow completed" | tee -a "$REPORT"
