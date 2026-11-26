# OpenNeuro DCM Pipeline — End-to-End Reproduction Report

**Dataset:** OpenNeuro AOMIC-PIOP1 (`ds002785`, version 2.0.0)
**Participants:** 20
**Environment:** macOS, MATLAB R2022b, SPM12, DataLad and git-annex
**Overall result:** Successful numerical reproduction of all tested outputs.

## 1. Objective

This report documents an end-to-end reproducibility experiment for the modular DataLad Dynamic Causal Modeling (DCM) pipeline.

The workflow comprises three independently versioned analysis modules:

1. BOLD extraction from OpenNeuro fMRIPrep derivatives.
2. Participant-level spectral DCM inversion using SPM12.
3. Group-level Parametric Empirical Bayes (PEB), including an intercept-only analysis and an age/sex covariate analysis.

The objective was to verify that the complete workflow could generate results numerically identical to the bundled reference outputs while preserving computational provenance.

## 2. Dataset and configuration

The experiment used AOMIC-PIOP1 (`ds002785`, version 2.0.0), pinned to OpenNeuro Git revision:

`7e9cc1bbc825b34ca315f37d4ed8a6d06686f842`

Twenty participants (`sub-0001` through `sub-0020`) were processed.

Each participant contributed 480 resting-state volumes (TR = 0.75 s; TE = 0.02762 s). Regional BOLD signals were extracted from six extended Multiple Demand Network (eMDN) regions.

Spectral DCM inversion used a fully connected six-region model and the SPM12 function `spm_dcm_fmri_csd`.

The one-group PEB included 20 participants. The covariate PEB included 17 participants with complete age and sex information, using mean-centered covariates and sex coding F = 0, M = 1.

## 3. Validated DataLad revisions

| Component | Validated Git revision |
|---|---|
| Superdataset | `756f3fe` |
| BOLD | `7891f4987d91fa1ea2a7ac74637cdc110f41d6f2` |
| DCM | `970d790621384f26319d5eb05902cd800a523bf3` |
| PEB | `6952d2b7e5d0f7a43db6f074d38b42e6a9857f20` |
| OpenNeuro | `7e9cc1bbc825b34ca315f37d4ed8a6d06686f842` |

These revisions identify the validated local reproduction, rather than the subsequently updated code-only publication branches.

## 4. Numerical validation results

The reproduced outputs were compared directly with the reference files bundled in the superdataset.

| Output | Values compared | Maximum absolute difference |
|---|---:|---:|
| BOLD ROI time series | 57,600 | 0 |
| Spectral DCM A matrices | 720 | 0 |
| Spectral DCM free energy | 20 | 0 |
| One-group PEB BMA | 36 | 0 |
| Covariate PEB — Intercept BMA | 36 | 0 |
| Covariate PEB — Age BMA | 36 | 0 |
| Covariate PEB — Sex BMA | 36 | 0 |

**All seven comparisons showed a maximum absolute numerical difference of zero.**

The BOLD validation covered all 20 participants, each with 480 time points and six ROIs.

The DCM validation covered all 20 estimated 6 × 6 connectivity matrices and their scalar free-energy values.

The PEB validation covered the 6 × 6 Bayesian model averaging connectivity matrices for the intercept-only model and the intercept, age, and sex effects of the covariate model.

Additional checks confirmed the expected dimensions and finite values of the nine exported covariate PEB matrices.

## 5. Computational execution

The complete workflow was executed from a clean publication baseline using:

`bash code/reproduce_openneuro.sh --from-scratch`

The orchestration successfully completed all 20 BOLD extractions and all 20 spectral DCM inversions.

Its initial execution stopped at the one-group PEB stage because the PEB wrapper assumed that DCM input models were stored through Git-annex. The newly generated models were instead tracked directly in Git.

Both PEB wrappers were subsequently corrected to support Git-tracked and Git-annex input models and to use robust MATLAB batch invocations.

The one-group and age/sex PEB analyses were then executed successfully through separate `datalad run` operations using the newly estimated DCM models. The earlier BOLD and DCM computations were not repeated.

The original orchestration did not reach its automatic final reporting stage; the numerical checks documented here were subsequently executed and verified.

## 6. Provenance verification

Each participant-level BOLD and DCM computation was recorded using DataLad.

The DCM input manifests identify the corresponding BOLD source module revision and input-file identifier.

The PEB manifests identify DCM revision:

`970d790621384f26319d5eb05902cd800a523bf3`

The one-group PEB manifest contains 20 DCM input entries. The age/sex PEB manifest contains 17.

The validated superdataset revision `756f3fe` records the four subdataset revisions together, providing a coherent local computational snapshot.

## 7. Replaying computations

The analysis modules document how to identify recorded DataLad execution commits and replay them using `datalad rerun`.

For example:

`datalad rerun --branch verify-rerun <RUN_COMMIT>`

A replay requires a compatible Git history, the required input data and the scientific software environment. The verification branch should be new, and the working tree should be clean.

DataLad records computational commands and data dependencies; numerical comparisons establish whether the reproduced scientific outputs match the references.

## 8. Scope and limitations

This experiment establishes exact numerical agreement in the tested macOS, MATLAB R2022b and SPM12 environment. It does not establish numerical identity across arbitrary operating systems, MATLAB versions or hardware platforms.

The reproduction is a focused 20-participant demonstration, not a validation of the original large-scale HTCondor/RIA deployment.

The validated execution revisions were created locally. The public code-only repositories can be updated independently without publishing the locally generated participant-level execution histories or annex content.

The PEB wrappers were corrected during the reproduction experiment. Consequently, the full workflow was completed through recorded module executions following the initial orchestration failure, rather than through one uninterrupted orchestration invocation.

## 9. Conclusion

The three-module OpenNeuro DataLad pipeline successfully reproduced the reference BOLD signals, subject-level spectral DCM connectivity estimates and free energies, and group-level PEB Bayesian model averaging estimates.

All tested numerical differences were zero.

The experiment demonstrates that DataLad can preserve traceable computational histories and cross-module provenance for the complete BOLD → DCM → PEB workflow in the tested software environment.
