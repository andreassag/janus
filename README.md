# janus

**janus** is a [Nextflow](https://www.nextflow.io/) pipeline for general-purpose bacterial isolate and MAG
characterization, structural & functional annotation, protein classification, and unified MultiQC reporting.

## Features

- **Assembly QC & completeness**: QUAST (default on), CheckM2, GUNC chimerism detection, and BUSCO (`genome` or
  `proteins` mode)
- **Taxonomy & ANI**: GTDB-Tk phylogenomic classification and skani pairwise ANI / sketch database search
- **Structural & core annotation**: Bakta with per-sample `complete`, `gram`, and `locus_prefix` via validated CSV
  samplesheet (`nf-schema`)
- **Proteome-wide functional & structural classification**:
  - eggNOG-mapper (default on)
  - InterProScan (Pfam, TIGRFAM, InterPro signatures)
  - KOfamScan (KEGG Orthology HMMs)
  - Targeted HMMER (`hmmsearch`) and DIAMOND (`blastp`) screening (`all` or `hypotheticals` `.faa`)
  - Subcellular localization & membrane topology: PSORTb (reusing samplesheet `gram`) and TMbed
  - Structure-based remote homology: Foldseek + ProstT5
  - Cross-sample protein family clustering: MMseqs2 `easy-linclust`
- **Unified per-protein annotation merge**: Joins Bakta CDS annotations with all enabled protein classifiers into
  `<prefix>.protein_annotations.tsv`
- **Consolidated MultiQC report**: Interactive HTML cohort report aggregating QUAST, CheckM2, BUSCO, GTDB-Tk, Bakta,
  protein classification summary, and `software_versions.yml`
- **Automatic database caching**: Bakta, eggNOG, CheckM2, GUNC, BUSCO, KOfamScan, and Foldseek ProstT5 weights
  auto-download and cache under `.janus/<tool>/`

## Requirements

- [Nextflow](https://www.nextflow.io/) >= 25.10.0 (Java 17+)
- [Docker](https://www.docker.com/), [Singularity](https://sylabs.io/singularity/), [Apptainer](https://apptainer.org/),
  [Podman](https://podman.io/), or [Conda](https://docs.conda.io/)

## Quick start

```bash
nextflow run andreassag/janus \
    --input assets/samplesheet.csv \
    --outdir results \
    -profile docker
```

## Input

A CSV samplesheet with columns:

| Column         | Required | Description                                                   |
| -------------- | -------- | ------------------------------------------------------------- |
| `sample`       | Yes      | Unique sample identifier (no spaces)                          |
| `fasta`        | Yes      | Path to genome FASTA file (`.fa`, `.fas`, `.fna`, `.fasta`)   |
| `complete`     | No       | `true` if genome is fully assembled (default: `false`)        |
| `gram`         | No       | Gram stain: `+`, `-`, or `?` (default: `?`)                   |
| `locus_prefix` | No       | Prefix for locus tags and output files (default: sample name) |

## Key parameters

| Parameter              | Default    | Description                                                  |
| ---------------------- | ---------- | ------------------------------------------------------------ |
| `--input`              | _required_ | Path to samplesheet CSV                                      |
| `--outdir`             | `results`  | Output directory                                             |
| `--quast_run`          | `true`     | Run QUAST assembly QC                                        |
| `--checkm2_run`        | `false`    | Run CheckM2 completeness & contamination                     |
| `--gunc_run`           | `false`    | Run GUNC chimerism check                                     |
| `--busco_run`          | `false`    | Run BUSCO completeness (`--busco_mode genome` or `proteins`) |
| `--gtdbtk_run`         | `false`    | Run GTDB-Tk taxonomy (requires `--gtdbtk_db`)                |
| `--skani_run`          | `false`    | Run skani pairwise ANI (and `--skani_db` search if provided) |
| `--bakta_run`          | `true`     | Run Bakta structural annotation                              |
| `--eggnog_run`         | `true`     | Run eggNOG-mapper on Bakta `.faa`                            |
| `--interproscan_run`   | `false`    | Run InterProScan (requires `--interproscan_db`)              |
| `--kofamscan_run`      | `false`    | Run KOfamScan KEGG Orthology assignment                      |
| `--hmmer_run`          | `false`    | Run HMMER `hmmsearch` (requires `--hmmer_hmm`)               |
| `--diamond_run`        | `false`    | Run DIAMOND `blastp` (requires `--diamond_db`)               |
| `--psortb_run`         | `false`    | Run PSORTb subcellular localization                          |
| `--tmbed_run`          | `false`    | Run TMbed transmembrane & signal peptide prediction          |
| `--foldseek_run`       | `false`    | Run Foldseek + ProstT5 search (requires `--foldseek_db`)     |
| `--mmseqs_cluster_run` | `false`    | Run cohort-wide MMseqs2 protein clustering                   |
| `--protein_merge_run`  | `true`     | Merge Bakta & enabled protein classifiers into unified TSV   |
| `--multiqc_run`        | `true`     | Generate unified MultiQC HTML report                         |

Run `nextflow run andreassag/janus --helpFull` for all database and advanced options.

## Profiles

| Profile       | Description                                    |
| ------------- | ---------------------------------------------- |
| `docker`      | Run with Docker containers                     |
| `singularity` | Run with Singularity containers                |
| `apptainer`   | Run with Apptainer containers                  |
| `podman`      | Run with Podman containers                     |
| `conda`       | Run with Conda environments                    |
| `test`        | Compact 2-sample bacterial test dataset        |
| `test_full`   | Full 3-genome bacterial reference test dataset |

## Citations

If you use janus in your research, please cite the tools it wraps. See [CITATIONS.md](CITATIONS.md).

## License

[MIT](LICENSE)
