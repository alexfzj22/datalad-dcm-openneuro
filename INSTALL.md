# Installation and execution

This guide explains how to install and run the three-module [DataLad DCM pipeline](README.md) using OpenNeuro AOMIC-PIOP1 (`ds002785`, version `2.0.0`). The demonstration runs on a local workstation; it does not require HTCondor, an institutional filesystem, or a DataLad RIA store.

## 1. Requirements

Install the following before cloning the pipeline:

- **Git, DataLad, git-annex, Bash, and Python 3** (available on your `PATH`).
- **MATLAB** with a valid licence (the validated environment used MATLAB R2022b).
- **SPM12**, including the spectral DCM and PEB functions.
- **Internet access and sufficient disk space** to retrieve OpenNeuro fMRIPrep derivatives. The full workflow downloads several gigabytes of imaging data.

Check the command-line tools:

```bash
for cmd in git datalad git-annex python3 bash; do
    command -v "$cmd" || exit 1
done
datalad --version
git annex version
```

The pipeline was numerically validated on macOS. Other environments may work but have not been independently established by this demonstration.

## 2. Clone the pipeline and install subdatasets

```bash
datalad clone https://github.com/alexfzj22/datalad-dcm-openneuro.git DCM_OpenNeuro
cd DCM_OpenNeuro

datalad get -n bolds dcm peb openneuro
datalad subdatasets
git submodule status
```

The four subdatasets are:

| Directory | Role |
|---|---|
| `bolds/` | Extract regional BOLD signals from fMRIPrep derivatives |
| `dcm/` | Estimate subject-level spectral DCMs |
| `peb/` | Estimate group-level PEB models |
| `openneuro/` | Pinned source imaging dataset |

The source dataset is pinned to commit `7e9cc1bbc825b34ca315f37d4ed8a6d06686f842` (OpenNeuro `ds002785`, v2.0.0). The checkout initially contains metadata and annex pointers rather than all imaging files; the processing scripts retrieve required content as needed.

If a repository is still private, GitHub authentication is required. Do not change the pinned subdataset revisions when reproducing the reference results.

## 3. Configure MATLAB and SPM12

Set the absolute paths for your installation **in the terminal where you will run the pipeline**:

```bash
export MATLAB_CMD="/absolute/path/to/matlab"
export SPM12_PATH="/absolute/path/to/spm12"
```

For example, on the macOS system used for validation:

```bash
export MATLAB_CMD="$HOME/Applications/MATLAB_R2022b.app/bin/matlab"
export SPM12_PATH="$HOME/Documents/MATLAB/spm12_dcm/spm12"
```

Verify the paths:

```bash
test -x "$MATLAB_CMD" && echo "MATLAB OK"
test -d "$SPM12_PATH" && echo "SPM12 OK"
```

`MATLAB_CMD` must point to an executable file. No `pipeline.env` file is necessary. Leave the bundled reference dataset selected unless you intentionally use alternative references:

```bash
unset OPENNEURO_REFERENCE_ROOT
```

## 4. Choose an execution mode

**Use a fresh clone for each mode.** The script creates execution branches and records results in the subdatasets; running the pilot first and then the full workflow in the same checkout is not a clean from-scratch test.

### One-participant pilot

From the superdataset root, with both environment variables set:

```bash
bash code/reproduce_openneuro.sh --pilot
```

The pilot extracts BOLD signals and estimates a spectral DCM for `sub-0001`, then compares their CSV matrices with the bundled references. **It does not run PEB.**

### Complete 20-participant workflow

In a **separate fresh clone** prepared using Steps 2–3:

```bash
bash code/reproduce_openneuro.sh --from-scratch
```

The complete workflow performs 20 BOLD extractions, 20 DCM inversions, one-group PEB for 20 participants, and age/sex PEB for 17 participants. It validates the generated CSV matrices against the reference package. This mode requires more compute time and disk space than the pilot.

Both modes require clean Git working trees at the start. The orchestrator is **not a resume manager**: after an interruption, inspect the affected module and its execution branch before deciding how to continue.

## 5. Find outputs and validation reports

| Output | Location |
|---|---|
| BOLD time series and metadata | `bolds/results/bold_signals/` |
| Estimated DCM models | `dcm/dcm_output/dcm_models/` |
| DCM connectivity matrices | `dcm/dcm_output/dcm_matrices/` |
| One-group PEB | `peb/peb_results/emdn/` |
| Age/sex PEB | `peb/peb_results/emdn_openneuro17/` |

By default, orchestration reports are written **outside** the superdataset, under `../openneuro-reproduction-reports/`. To choose a different location, set `OPENNEURO_REPORT_DIR` before running the script.

The reference package is in `reference/`. The [reproduction report](reports/REPRODUCTION_REPORT.md) documents the validated scientific results, provenance, and limitations. Module READMEs provide instructions for `datalad rerun` and manual numerical validation.

DataLad records execution commands in Git history. Generated data may be stored in Git or git-annex; **pushing Git commits alone does not necessarily publish annexed file content**.

## 6. Common problems

- **Clone or subdataset installation fails:** Check the GitHub URLs in `.gitmodules` and confirm access permissions if repositories are private.
- **MATLAB/SPM12 cannot be found:** Recheck `MATLAB_CMD` and `SPM12_PATH`; the variables must be set in the execution shell.
- **OpenNeuro input retrieval fails:** Confirm internet connectivity and that the pinned `openneuro/` checkout is intact. The source BOLD and mask files are retrieved through OpenNeuro's public annex content source.
- **Dirty working tree or existing output files:** Use a fresh clone for a new full run; do not delete or reset an existing experiment without preserving its DataLad history.
- **git-annex warns that GitHub is not a content remote:** GitHub hosts the Git history, not necessarily large annexed data; obtain source imaging files through the OpenNeuro content remote.

For dataset details, numerical validation evidence, and provenance, see [README.md](README.md) and [REPRODUCTION_REPORT.md](reports/REPRODUCTION_REPORT.md).
