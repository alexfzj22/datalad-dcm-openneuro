# Installation and Reproduction Guide

This guide accompanies the [DataLad DCM Pipeline — OpenNeuro Reproducibility Demonstration](README.md). It describes the **clean, local-workstation release** using OpenNeuro AOMIC-PIOP1 (`ds002785`, version 2.0.0), rather than the original eNKI/HTCondor/RIA deployment.

> **Publication status (25 November 2026):** The four `alexfzj22` GitHub repositories have been created as **private** repositories, and their publication URLs are shown below. The commands will require suitable GitHub authentication until their visibility is changed to public. A fresh GitHub-based clone has **not yet** been independently verified. The clean local pilot has passed exact numerical comparisons for BOLD and DCM.

## 1. Software and data prerequisites

| Dependency | Role | Notes |
|---|---|---|
| Git | Repository/version management | Required |
| DataLad | Superdataset, subdataset and run management | Required |
| git-annex | Retrieval and provenance for large files | Required |
| MATLAB | Execution of processing functions | **R2022b** used in the validated tests; valid licence required |
| SPM12 | BOLD/ROI processing and spectral DCM/PEB | Must include spectral DCM functions |
| Bash | Script orchestration | Required |
| Python 3 | CSV and metadata validation | Required |
| Internet access | Fetch fMRIPrep derivatives | Public OpenNeuro S3 source |

No HTCondor scheduler, DataLad RIA store, institutional filesystem mount or `pipeline.env` configuration file is required for this local demo. The clean workflow has been tested on macOS; Linux may work with equivalent software but is not claimed here as independently validated.

Verify the command-line dependencies:

```bash
for cmd in git datalad git-annex python3 bash; do
    command -v "$cmd" || exit 1
done

datalad --version
git annex version
```

## 2. Clone the superdataset

The intended primary repository is:

```text
https://github.com/alexfzj22/datalad-dcm-openneuro.git
```

Clone it with DataLad:

```bash
datalad clone \
  https://github.com/alexfzj22/datalad-dcm-openneuro.git \
  DCM_OpenNeuro_public
cd DCM_OpenNeuro_public
```

The superdataset records the exact Git commit IDs for its four subdatasets. When the source is private, authenticate with GitHub before cloning. Do not use machine-specific local paths in `.gitmodules`.

## 3. Install and inspect all four subdatasets

```bash
datalad get -n bolds dcm peb openneuro

datalad subdatasets
git submodule status
```

Expected subdataset roles and destinations:

| Local path | Git source |
|---|---|
| `bolds/` | `https://github.com/alexfzj22/datalad-dcm-bolds.git` |
| `dcm/` | `https://github.com/alexfzj22/datalad-dcm-models.git` |
| `peb/` | `https://github.com/alexfzj22/datalad-dcm-peb.git` |
| `openneuro/` | `https://github.com/OpenNeuroDatasets/ds002785.git` |

**Before public release**, confirm that these exact module URLs are committed into the superdataset's `.gitmodules`. During local preparation, the three module URLs were still relative to the local superdataset and therefore are not yet a verified public-clone configuration.

The OpenNeuro subdataset must resolve to this pinned revision:

```text
7e9cc1bbc825b34ca315f37d4ed8a6d06686f842
```

Check:

```bash
git -C openneuro rev-parse HEAD
```

The source Git checkout initially contains annex pointers and metadata, not all of the original MRI content. This is expected.

## 4. Configure MATLAB and SPM12

Set both variables in the terminal where you will run the pipeline:

```bash
export MATLAB_CMD="/absolute/path/to/matlab"
export SPM12_PATH="/absolute/path/to/spm12"
```

**Example — the macOS environment used during validation** (replace with your own locations):

```bash
export MATLAB_CMD="$HOME/Applications/MATLAB_R2022b.app/bin/matlab"
export SPM12_PATH="$HOME/Documents/MATLAB/spm12_dcm/spm12"
```

Check:

```bash
test -x "$MATLAB_CMD" && echo "MATLAB OK"
test -d "$SPM12_PATH" && echo "SPM12 directory OK"
```

The BOLD and DCM MATLAB launchers rely on the module's `code/pipeline/` functions, and the wrappers use `SPM12_PATH` to access the SPM installation. Do not substitute a merely named command for `MATLAB_CMD` unless it resolves to an executable filesystem path accepted by the scripts.

No `config/pipeline.env` is supplied or required. You may place the two `export` statements in a local, untracked shell setup file if desired.

## 5. Verify the public input paths

The BOLD wrapper retrieves three fMRIPrep files per subject: preprocessed BOLD NIfTI, brain mask and nuisance confound TSV. For `sub-0001`:

```bash
SUB=sub-0001
FUNC="derivatives/fmriprep/${SUB}/func"
PREFIX="${SUB}_task-restingstate_acq-mb3"

BOLD="${FUNC}/${PREFIX}_space-MNI152NLin2009cAsym_desc-preproc_bold.nii.gz"
MASK="${FUNC}/${PREFIX}_space-MNI152NLin2009cAsym_desc-brain_mask.nii.gz"
CONFOUNDS="${FUNC}/${PREFIX}_desc-confounds_regressors.tsv"

git -C openneuro ls-files -- "$BOLD" "$MASK" "$CONFOUNDS"
git -C openneuro annex whereis "$BOLD"
git -C openneuro annex whereis "$MASK"
```

The verified pinned dataset advertises the BOLD and mask under `s3-PUBLIC`. A Git-annex `whereis` entry advertises content availability; a successful download verifies actual retrieval.

To obtain the first subject's files explicitly:

```bash
(
    cd openneuro
    datalad get "$BOLD" "$MASK" "$CONFOUNDS"
)
```

The wrapper also calls `datalad get` automatically when necessary. Do **not** enable `s3-PRIVATE` merely because DataLad mentions it during clone; the public demonstration uses the public content source.

## 6. Check the reference package

The superdataset distributes **86 reference files** in ordinary Git:

| Location | CSV | MAT |
|---|---:|---:|
| `reference/bolds/` | 20 | 20 |
| `reference/dcm/` | 20 | 20 |
| `reference/peb/` | 4 | 2 |
| **Total** | **44** | **42** |

Confirm availability:

```bash
find reference -type f -name '*.csv' | wc -l
find reference -type f -name '*.mat' | wc -l
```

Expected counts: **44** and **42**. These files are comparison references; the numerical workflow recomputes its own outputs from the OpenNeuro derivatives.

The default reference root is the repository's `reference/` directory. Unless intentionally comparing with an alternative validated dataset, clear any local override:

```bash
unset OPENNEURO_REFERENCE_ROOT
```

## 7. Run the one-participant pilot

Start from a **clean superdataset** with clean `bolds`, `dcm`, `peb` and `openneuro` worktrees. The orchestrator creates timestamped execution branches, so do not run it in a checkout containing uncommitted experiments or previous execution results.

```bash
git status --short
for ds in bolds dcm peb openneuro; do
    git -C "$ds" status --short
done

bash code/reproduce_openneuro.sh --pilot
```

The pilot runs:

1. BOLD signal extraction for `sub-0001`, yielding a 480 × 6 matrix.
2. A six-node spectral DCM inversion for `sub-0001`, yielding a 6 × 6 A-matrix.
3. Exact numerical comparison against `reference/bolds/sub-0001.csv` and `reference/dcm/sub-0001.csv`.

**PEB is not executed in pilot mode.** The clean local pilot already produced `max_absolute_difference=0` for both reference comparisons. A fresh GitHub-based pilot should be completed before declaring the published release independently verified.

The script creates timestamped `reproduce-pilot-*` branches in all three analysis subdatasets and records commands using `datalad run`. Its report is written outside the working superdataset, by default in a sibling folder:

```text
../openneuro-reproduction-reports/reproduction_pilot_<timestamp>.txt
```

To choose another report directory, set `OPENNEURO_REPORT_DIR` beforehand.

## 8. Run all 20 participants and both PEB models

For the complete reproducibility demonstration, begin from the published code-only baseline, not the pilot execution branches:

```bash
bash code/reproduce_openneuro.sh --from-scratch
```

The full workflow executes 20 BOLD extractions, 20 subject-level spectral DCM inversions, and two group analyses: an intercept-only PEB for 20 participants and a centred age/sex PEB for 17 participants. It compares **44 CSV matrices** with the bundled reference package. The age/sex complete-case sample excludes `sub-0011`, `sub-0013` and `sub-0017`.

**Validation distinction:** the original development repositories successfully reproduced all 44 matrices exactly. The clean publication repository has passed only the one-participant pilot so far; a full clean-repository run is not yet claimed.

The full run uses more compute resources and downloads input data for the additional participants. The script is not a resume manager: if a run is interrupted, inspect the execution branches and datasets rather than simply invoking it again in place.

## 9. DataLad outputs and provenance

| Module | Output path | Primary output |
|---|---|---|
| BOLD | `bolds/results/bold_signals/` | BOLD time-series MAT/CSV, metadata and manifest |
| DCM | `dcm/dcm_output/dcm_models/`, `dcm/dcm_output/dcm_matrices/` | DCM model MAT, A-matrix CSV, metadata and manifest |
| PEB | `peb/peb_results/emdn/`, `peb/peb_results/emdn_openneuro17/` | Group PEB/BMA MAT results, CSVs and manifests |

`datalad run` records the commands in the subdataset's Git history. Binary MATLAB results are normally placed in git-annex, while the bundled `reference/` copies are regular Git objects. Generated annex files remain in the local clone unless explicitly published to an available annex content store; pushing Git history to GitHub alone does **not** transfer their contents.

The provenance summary `provenance/source_commits.txt` identifies the corresponding original validated source revisions.

## 10. Troubleshooting

**GitHub clone reports permission denied or repository not found.** Confirm that you are authenticated while the repositories are private, or verify that the intended public release has been enabled. Confirm `.gitmodules` points to the GitHub module URLs rather than local relative paths.

**Git-annex reports that GitHub `origin` is not a usable content remote.** This is normal. For source imaging data, use the OpenNeuro `s3-PUBLIC` remote. For freshly computed MAT files, content resides locally unless a separate annex store has been configured.

**SPM12 or MATLAB unavailable.** Check that `MATLAB_CMD` points to an executable and `SPM12_PATH` to an existing installation. MATLAB R2022b was used for the validation.

**Unexpected OpenNeuro revision.** Run `git -C openneuro rev-parse HEAD` and compare with the exact pinned hash in Section 3. Do not silently update to the latest version; the workflow deliberately rejects a different revision.

**`Dirty working tree` or existing execution branch.** The orchestrator requires clean module worktrees and uses fresh timestamped branches. Inspect `git status` in the parent and in each module before running.

**`permission denied` while saving an existing `.mat` file.** The file may be a read-only git-annex symlink from a prior run. Prefer a fresh execution branch and let `datalad run` manage declared outputs. For a deliberate manual re-execution, inspect the existing output and use `git annex unlock` only if appropriate; do not directly modify the annex object.

**Root-level `DCM_<date>.mat` appears.** The public DCM module includes an SPM12 temporary-filename correction validated on `sub-0001`. Confirm that the publication DCM revision includes this fix.

**MATLAB CoreText font warnings on macOS.** These warnings occurred during a successful validation and were not the cause of the DCM execution failure encountered in an earlier direct rerun.

## 11. Final release checklist

Before advertising the repositories as public and independently reproducible:

- [ ] Publish each analysis module's pinned commit to its GitHub repository.
- [ ] Replace local relative `.gitmodules` URLs with the correct GitHub URLs and commit the change.
- [ ] Push the superdataset and verify that `reference/` is included as ordinary Git content.
- [ ] Review the short publication history, licences and any third-party resources before changing visibility.
- [ ] Perform a **fresh clone from GitHub** and install all four subdatasets.
- [ ] Verify the pinned OpenNeuro revision and public input retrieval.
- [ ] Run the pilot in that new clone and check both numerical comparisons.
- [ ] Distinguish the independently verified pilot from the original 44/44 full-run verification in release materials.

## Additional documentation

See the top-level [README.md](README.md), module-specific `README.md` files, and `provenance/source_commits.txt`. Consult the OpenNeuro, SPM12, DataLad and git-annex projects for software- and dataset-specific licences and citation guidance.
