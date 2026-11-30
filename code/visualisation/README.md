# Figure 2: OpenNeuro DCM pipeline visualization

This directory provides the MATLAB function `make_openneuro_figure2.m` and its accompanying provenance manifest, `figure2_provenance.tsv`. The function regenerates the four-panel manuscript Figure 2 from outputs of the OpenNeuro DataLad BOLD → spectral DCM → PEB workflow. It does **not** recompute BOLD extraction, DCM, or PEB.

## Figure contents

- **A — Regional BOLD time series:** six eMDN regions for `sub-0001`, 480 samples at TR = 0.75 s; signals standardized per region and vertically offset for display.
- **B — Subject-level spectral DCM:** 6 × 6 posterior effective-connectivity A-matrix for `sub-0001`.
- **C — Group-level PEB/BMA:** 6 × 6 Bayesian model-averaged connectivity matrix from the one-group PEB analysis of 20 participants. Panels B and C use one symmetric color scale centered at zero and thin grid lines.
- **D — DataLad provenance replay:** published original/replay Git commits and their matching SHA-256 checksums for the exported DCM and PEB CSV matrices, as recorded in `figure2_provenance.tsv`.

Panel D describes the **verified replay experiment**. It does **not** automatically establish that `datalad rerun` has been executed successfully in the reader's current checkout. Git commit identifiers from the original HPC test do not necessarily exist in an independent public clone.

## Requirements

- MATLAB R2023a or a compatible recent release with `readmatrix`, `readlines`, `tiledlayout`, and `exportgraphics`.
- A clone of the public OpenNeuro superdataset, with `bolds/`, `dcm/`, `peb/`, and `openneuro/` subdatasets installed.
- Successful execution of the workflow (`bash code/reproduce_openneuro.sh --from-scratch`), or equivalent locally produced output CSVs in the paths below.
- No SPM graphics or display server is required to **generate the plot**; estimation itself requires MATLAB and SPM12.

## Required local output files

All paths are relative to the **superdataset root**:

| Panel | Input CSV |
| --- | --- |
| A | `bolds/results/bold_signals/sub-0001_emdn_bold_signals_mni.csv` |
| B | `dcm/dcm_output/dcm_matrices/spDCM_sub-0001_emdn_Amatrix.csv` |
| C | `peb/peb_results/emdn/bma_A_emdn_Intercept.csv` |
| D | `code/visualisation/figure2_provenance.tsv` (included in the repository) |

The expected CSV sizes are 480 × 6 (BOLD) and 6 × 6 (both connectivity matrices). All values must be finite.

## Generate the figure

From the superdataset root in MATLAB:

```matlab
addpath(fullfile(pwd,'code','visualisation'));
make_openneuro_figure2(pwd);
```

Or on the `juseless` compute node (replace the clone directory with your own):

```bash
export MATLAB_CMD=/usr/bin/matlab914
"$MATLAB_CMD" -batch "addpath(fullfile(pwd,'code','visualisation')); make_openneuro_figure2(pwd);"
```

Run this command **from the superdataset root**. Alternatively, call `make_openneuro_figure2('/absolute/path/to/pipeline','/absolute/path/to/output')`.

By default, the function writes to a sibling directory named `figure2_output/` (outside the superdataset). It exports:

```text
figure2_output/
├── Figure2_OpenNeuro_DCM.pdf
├── Figure2_OpenNeuro_DCM.png
├── Figure2A_BOLD.png
├── Figure2B_DCM.png
├── Figure2C_PEB.png
├── Figure2D_DataLad.png
└── figure2_provenance.tsv
```

The PDF uses vector export; the PNG files are rendered at 400 dpi. Keep the tested/approved manuscript PDF and PNG under the superdataset's `figures/` directory as separately committed publication artifacts, if desired. Generated files from a different MATLAB renderer can look slightly different.

## Provenance file and checksums

`figure2_provenance.tsv` has five tab-separated columns:

`analysis`, `original_commit`, `rerun_commit`, `output_path`, `sha256`.

The `sha256` field contains the **full SHA-256 digest**, verified by comparing the original and replayed **CSV contents** with `sha256sum` on `juseless` after a successful `datalad rerun`:

| Analysis | Original commit | Replay commit | Verified CSV SHA-256 |
| --- | --- | --- | --- |
| DCM | `da144b91` | `5d2b246` | `7cb18370dd1e8ca0cf51387eb19793bafeeaf288a21bd569fdcb907ebd1572d2` |
| One-group PEB | `acae110` | `5b80fa9` | `fc798b661a16f8890ba1ceaab63cfc2348fbb794b4f35c53206459682917b978` |

These checksums are **not from the full 20-participant workflow log** (`openneuro_full_reproduction.log`): that log contains numerical reference comparisons, and the SHA-256 evidence was generated separately from the replay commits. The checksums could also be preserved in a dedicated replay-verification log or provenance manifest, which is why this TSV is included.

The figure displays shortened prefixes to fit Panel D; the file retains the complete hashes. Identical SHA-256 digests establish byte-identical **exported CSV matrices**, not necessarily byte-identical MATLAB `.mat` files or an identical numerical environment on another machine.

### Independently verify published replay evidence (if the original commits exist locally)

Inside `dcm/`:

```bash
git show da144b91:dcm_output/dcm_matrices/spDCM_sub-0001_emdn_Amatrix.csv > /tmp/dcm_original_A.csv
git show 5d2b246:dcm_output/dcm_matrices/spDCM_sub-0001_emdn_Amatrix.csv > /tmp/dcm_rerun_A.csv
sha256sum /tmp/dcm_original_A.csv /tmp/dcm_rerun_A.csv
```

Inside `peb/`:

```bash
git show acae110:peb_results/emdn/bma_A_emdn_Intercept.csv > /tmp/peb_original_A.csv
git show 5b80fa9:peb_results/emdn/bma_A_emdn_Intercept.csv > /tmp/peb_rerun_A.csv
sha256sum /tmp/peb_original_A.csv /tmp/peb_rerun_A.csv
```

The commands above will fail if the replay commits are absent (as they may be in a new public clone). This does **not** prevent generating the figure from local scientific outputs: Panel D intentionally reports the published replay experiment. To demonstrate **new** replay reproducibility, use `datalad rerun` in a separate preserved checkout/branch, capture its new Git commit ID, and compare the resulting scientific outputs; do not replace the published SHA-256 values unless the caption and evidence are updated accordingly.

## Important limitations

1. The full workflow may require several gigabytes of OpenNeuro derivatives; use the documented orchestrator instead of retrieving the entire OpenNeuro dataset.
2. `datalad rerun` requires the MATLAB/SPM12 environment and access to cross-subdataset inputs. Those dependencies are not fully reconstructed by the per-module DataLad `run` record alone.
3. The figure's panel D shows **published historical evidence**, not a live local verification result. It must not be labeled as a new successful replay solely because the provenance TSV was read.
4. The plotted A-matrix orientation is inherited from the exported CSV; see the modeling documentation for interpretation of row and column directions.
