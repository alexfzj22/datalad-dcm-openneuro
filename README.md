# DataLad DCM Pipeline — OpenNeuro Reproducibility Demonstration

**A modular, provenance-aware workflow for resting-state spectral Dynamic Causal Modelling (spDCM) and group-level Parametric Empirical Bayes (PEB), using DataLad, git-annex, MATLAB and SPM12.**

> **Release status (25 November 2026):** This repository is being prepared for public release. Its four GitHub repositories are initially private. The original 20-participant workflow was verified against **44/44 reference CSV matrices with a maximum absolute difference of zero**; the newly assembled, clean publication repository has independently passed a **one-participant BOLD/DCM pilot (2/2 exact matches)**. A full 20-participant execution from the clean publication repository and a fresh unauthenticated GitHub clone are **not yet reported as validated**.

## Overview and scientific motivation

Dynamic Causal Modelling (DCM) estimates directed, or *effective*, connectivity among brain regions using a Bayesian generative model. Resting-state spectral DCM models the cross-spectral properties of regional BOLD signals. Parametric Empirical Bayes (PEB) provides a hierarchical framework for estimating group effects and examining covariates.

Reproducing DCM studies requires more than sharing MATLAB functions: participants, imaging derivatives, ROI definitions, nuisance-regression choices, model specifications, covariates, processing order and the versions of input datasets must be identifiable. This project demonstrates how to organise those dependencies into independently versioned DataLad modules while recording their computational provenance.

The code originated in a larger, HTCondor-enabled DataLad DCM framework. **This GitHub release is a focused local-workstation demonstration**, not a deployment of the original eNKI/HTCondor/RIA infrastructure. That broader framework's scalability is a design motivation; it is not a tested capability of this stripped-down release.

### Design principles

- **Separation of concerns:** imaging data, scientific MATLAB methods, software configuration, analysis outputs and computational provenance have distinct roles.
- **Modularity:** extraction, participant-level inversion and group-level inference live in separate DataLad subdatasets.
- **Pinned inputs:** the source OpenNeuro dataset and each module are fixed by Git commits in the superdataset.
- **Repeatable execution:** `datalad run` records the executed commands and their declared inputs/outputs.
- **Verifiable numerical results:** a bundled, ordinary-Git reference package permits direct comparison of newly generated CSV matrices.
- **Portability:** local MATLAB and SPM12 paths are provided through environment variables rather than being hard-coded into the analysis scripts.

## Dataset and scientific configuration

The demonstration uses **AOMIC-PIOP1**, OpenNeuro **`ds002785` version `2.0.0`**, pinned to:

```text
7e9cc1bbc825b34ca315f37d4ed8a6d06686f842
```

The source data are the publicly hosted **fMRIPrep resting-state derivatives**. The demonstration analyses 20 participants (`sub-0001` through `sub-0020`), with 480 volumes per participant (TR = 0.75 s; TE = 0.02762 s). It uses six eMDN regions: IFJL, IFJR, aINSL, aINSR, SMAL and SMAR.

The subject-level spectral DCM is a fully connected six-region model (a 6 × 6 connectivity matrix). The group stage contains:

1. **One-group PEB** across 20 subjects.
2. **Age/sex PEB** for 17 subjects with complete covariates (age and sex are mean-centred; sex is coded F = 0, M = 1). Participants `sub-0011`, `sub-0013` and `sub-0017` are excluded from this covariate analysis because the required covariate data are unavailable.

The workflows use the existing scientific MATLAB implementations. The public DCM version additionally specifies an isolated temporary filename for SPM12's automatic save to avoid stray `DCM_<date>.mat` files in the module root; its participant-level connectivity output was verified unchanged.

## Three-module architecture

```text
OpenNeuro AOMIC-PIOP1, ds002785 v2.0.0
      |  public fMRIPrep resting-state BOLD, mask, confounds
      v
bolds/  — Module 1: nuisance regression + eMDN ROI extraction
      |  480 × 6 BOLD time series (MAT, CSV) + metadata/provenance
      v
dcm/    — Module 2: SPM12 spectral DCM inversion
      |  subject-level model (MAT) + 6 × 6 A-matrix (CSV)
      v
peb/    — Module 3: group-level Bayesian inference
      |  one-group (n=20) and age/sex (n=17) PEB + BMA outputs
      v
Numerical comparison with 44 bundled reference CSV matrices
```

| Module | GitHub repository | Main entry point | Principal outputs |
|---|---|---|---|
| **`bolds/`** | [`datalad-dcm-bolds`](https://github.com/alexfzj22/datalad-dcm-bolds) | `code/participant_job_openneuro` | Regional BOLD `.mat`/`.csv`, JSON metadata, input provenance |
| **`dcm/`** | [`datalad-dcm-models`](https://github.com/alexfzj22/datalad-dcm-models) | `code/participant_job_openneuro` | Subject DCM `.mat`, A-matrix `.csv`, JSON and input provenance |
| **`peb/`** | [`datalad-dcm-peb`](https://github.com/alexfzj22/datalad-dcm-peb) | `code/run_peb_openneuro.sh`, `code/run_peb_covariates_openneuro.sh` | Group PEB/BMA `.mat`, exported matrices and provenance |

**Superdataset:** [`alexfzj22/datalad-dcm-openneuro`](https://github.com/alexfzj22/datalad-dcm-openneuro). **Imaging source:** [`OpenNeuroDatasets/ds002785`](https://github.com/OpenNeuroDatasets/ds002785). The OpenNeuro repository is an *external* fourth subdataset, not a copy of the imaging data inside this project.

## Repository layout

```text
DCM_OpenNeuro_public/
├── README.md                     Project overview (this file)
├── INSTALL.md                    Installation and execution guide
├── .gitmodules                   Exact subdataset sources and identities
├── code/
│   └── reproduce_openneuro.sh   Pilot/full-workflow orchestrator
├── provenance/
│   └── source_commits.txt        Original validated source revisions
├── reference/                   Ordinary Git files, ~38 MiB
│   ├── bolds/                   20 CSV + 20 MAT
│   ├── dcm/                     20 CSV + 20 MAT
│   └── peb/                     4 CSV + 2 MAT
├── bolds/                       Independent DataLad module
├── dcm/                         Independent DataLad module
├── peb/                         Independent DataLad module
└── openneuro/                   Pinned public source DataLad dataset
```

The **86 reference files** (44 CSV + 42 MAT) are stored as regular Git files in `reference/`; they are therefore accessible without fetching the historical Git-annex output stores. **Newly computed** module MAT files are instead tracked by git-annex, with their content initially present in the local execution clone. GitHub alone is not an annex content store for those newly generated files.

## Requirements

- Git, DataLad and git-annex.
- Bash and Python 3 for orchestration and numeric verification.
- MATLAB with a valid licence; **MATLAB R2022b** was used for the validated computations.
- **SPM12** with spectral DCM functions (`spm_dcm_fmri_csd`, `spm_dcm_peb_bmc`).
- Access to the public OpenNeuro S3 objects for the required fMRIPrep derivatives.
- Sufficient local memory and storage to process the BOLD derivatives.

The clean demonstration was tested on **macOS**. POSIX-compatible Linux installations are a reasonable target but have not been established as independently validated by the results reported here. **HTCondor and RIA stores are not prerequisites.** The original project's `config/pipeline.env` is **not part of this repository**; configure the two environment variables shown below.

## Quick start

For full installation instructions, see **[INSTALL.md](INSTALL.md)**. Once the repositories are public (or while authenticated to the private repositories), the workflow is:

```bash
datalad clone https://github.com/alexfzj22/datalad-dcm-openneuro.git DCM_OpenNeuro_public
cd DCM_OpenNeuro_public

datalad get -n bolds dcm peb openneuro

git submodule status

# Adjust to your own licensed MATLAB and SPM12 installations.
export MATLAB_CMD="/absolute/path/to/matlab"
export SPM12_PATH="/absolute/path/to/spm12"

# Do not override the bundled reference package.
unset OPENNEURO_REFERENCE_ROOT

# Reproduce BOLD extraction and DCM inversion for sub-0001.
bash code/reproduce_openneuro.sh --pilot
```

The `--pilot` mode runs one BOLD extraction and one spectral DCM inversion, checks both against the bundled CSV references and writes a report. It **does not** perform PEB.

To run all three modules for the 20 participants, starting from a clean publication baseline:

```bash
bash code/reproduce_openneuro.sh --from-scratch
```

The full mode runs 20 BOLD extractions, 20 DCM inversions, one 20-subject PEB model and one 17-subject age/sex PEB model; it compares **44 numerical CSV matrices** with the bundled references. It is computationally more demanding, and a full run of the newly constructed publication repository remains to be verified.

The orchestrator expects clean working trees, creates new timestamped execution branches in the analysis modules, and uses `datalad run` with declared outputs. Re-running it in a previously used working tree is **not** equivalent to starting from a fresh baseline. Consult INSTALL.md before repeating an execution.

## Reproducibility and provenance

Four layers support verification:

1. **Source identity:** the pinned `ds002785` revision and Gitlink revisions for `bolds`, `dcm`, `peb` and `openneuro` are recorded by the superdataset.
2. **Computational commands:** `datalad run` creates a Git-committed record of each run in the appropriate module.
3. **Input/output manifests:** the scripts record source identifiers, input file names, annex keys and relevant module revisions; subject-level modules also produce JSON metadata.
4. **Independent numeric references:** newly calculated BOLD/connection matrices are compared with the reference CSVs in `reference/`.

The reference package is a **comparison baseline**, not a replacement for obtaining the OpenNeuro inputs or executing MATLAB/SPM12. Reproducibility here refers to demonstrated numerical output equality in the specified environment, not universal identity across arbitrary software versions or hardware.

### Verification evidence available at preparation time

| Experiment | Outputs compared | Observed result |
|---|---:|---|
| Original validated 20-subject execution | 20 BOLD CSV + 20 DCM A-matrices + 4 PEB matrices | **44/44 exact; max abs. difference = 0** |
| Clean publication workspace, one-subject pilot (`sub-0001`) | BOLD 480 × 6 and DCM 6 × 6 | **2/2 exact; max abs. difference = 0** |
| Isolated SPM12 temporary-file fix, `sub-0001` | DCM 6 × 6 A-matrix | **Exact; no root-level `DCM_*.mat` produced** |

See `provenance/source_commits.txt` for links to the pre-publication source revisions. Computation-specific reports are produced outside the superdataset in a sibling directory named `openneuro-reproduction-reports/`, unless `OPENNEURO_REPORT_DIR` is configured.

## Scope and limitations

- The current release is a **20-subject reproducibility demonstration**, not the original full-scale HPC implementation.
- The bundled PEB model's covariate analysis uses **17 complete cases**; the intercept-only analysis uses all 20.
- No original MRI data are redistributed by the project; input derivatives are retrieved from OpenNeuro's public remote as needed.
- The GitHub repositories store code and bundled reference outputs. Locally computed annex content is not automatically uploaded to GitHub.
- Public repository accessibility, a fresh anonymous clone, and a complete full-mode execution in the clean release require final publication checks.

## Documentation, citation and reuse

- [INSTALL.md](INSTALL.md): installation, environment setup, running and troubleshooting.
- `bolds/README.md`, `dcm/README.md`, `peb/README.md`: module descriptions.
- `provenance/source_commits.txt`: source revision manifest.

For scientific use, cite the accompanying DCM/DataLad methods manuscript when its bibliographic details are available, as well as **SPM12/DCM**, **DataLad**, **git-annex** and the **AOMIC-PIOP1/OpenNeuro dataset** according to their respective citation guidance. No manuscript DOI or publication status is asserted here.

**Licensing:** MATLAB and SPM12 have their own terms. A project-wide redistribution licence and any required third-party asset permissions must be reviewed before switching the GitHub repositories from private to public; this document does not imply that a `LICENSE` file has already been committed.

## Acknowledgements

This project builds on the work of the developers of DataLad, git-annex, MATLAB/SPM12, OpenNeuro and fMRIPrep, whose tools make the analysis and its provenance tracking possible.
