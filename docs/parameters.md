# Parameters

## Input/output options

| Parameter  | Default    | Description                                       |
| ---------- | ---------- | ------------------------------------------------- |
| `--input`  | _required_ | Path to CSV samplesheet (sample, fasta required). |
| `--outdir` | `results`  | Output directory for results.                     |

## Database options

Both databases are downloaded automatically on first run and reused on subsequent runs. Point these to shared storage on
HPC systems or specify pre-downloaded database paths.

| Parameter         | Default                      | Description                                                  |
| ----------------- | ---------------------------- | ------------------------------------------------------------ |
| `--bakta_db`      | `null`                       | Path to existing Bakta database directory.                   |
| `--bakta_db_dir`  | `${launchDir}/.janus/bakta`  | Directory where the Bakta database is stored or downloaded.  |
| `--bakta_db_type` | `full`                       | Type of Bakta database to download (`full` or `light`).      |
| `--eggnog_db`     | `null`                       | Path to existing eggNOG database directory.                  |
| `--eggnog_db_dir` | `${launchDir}/.janus/eggnog` | Directory where the eggNOG database is stored or downloaded. |

## Bakta options

Per-sample settings (`complete`, `gram`, `locus_prefix`) are set via samplesheet columns, not pipeline parameters.
Additional advanced parameters (skip flags, translation table, Prodigal training file, etc.) are defined in
`conf/advanced.config`.

| Parameter            | Default | Description                                            |
| -------------------- | ------- | ------------------------------------------------------ |
| `--bakta_proteins`   | `null`  | Path to FASTA/GenBank file of trusted proteins.        |
| `--bakta_regions`    | `null`  | Path to GFF3 or GenBank file of pre-annotated regions. |
| `--bakta_hmms`       | `null`  | Path to custom HMM file for CDS annotation.            |
| `--bakta_extra_args` | `""`    | Additional CLI arguments passed directly to bakta.     |

## eggNOG-mapper options

Additional advanced search and annotation parameters are defined in `conf/advanced.config`.

| Parameter              | Default   | Description                                                          |
| ---------------------- | --------- | -------------------------------------------------------------------- |
| `--eggnog_run`         | `true`    | Run eggNOG-mapper on Bakta protein FASTA outputs (`*.faa`).          |
| `--eggnog_search_mode` | `diamond` | Search method: diamond, mmseqs, hmmer, no_search, cache, novel_fams. |
| `--eggnog_dmnd_db`     | `null`    | Path to custom search database file or directory.                    |
| `--eggnog_extra_args`  | `""`      | Additional CLI arguments passed verbatim to emapper.py.              |

## Module toggles

| Parameter              | Default | Description                                                      |
| ---------------------- | ------- | ---------------------------------------------------------------- |
| `--quast_run`          | `true`  | Run QUAST assembly QC.                                           |
| `--checkm2_run`        | `false` | Run CheckM2 completeness & contamination estimation.             |
| `--gunc_run`           | `false` | Run GUNC chimerism check.                                        |
| `--busco_run`          | `false` | Run BUSCO lineage completeness (`--busco_mode genome/proteins`). |
| `--gtdbtk_run`         | `false` | Run GTDB-Tk taxonomic classification.                            |
| `--skani_run`          | `false` | Run skani pairwise ANI (and optional DB search).                 |
| `--bakta_run`          | `true`  | Run Bakta structural annotation.                                 |
| `--eggnog_run`         | `true`  | Run eggNOG-mapper functional annotation.                         |
| `--interproscan_run`   | `false` | Run InterProScan domain/signature annotation.                    |
| `--kofamscan_run`      | `false` | Run KOfamScan KEGG Orthology assignment.                         |
| `--hmmer_run`          | `false` | Run targeted HMMER `hmmsearch`.                                  |
| `--diamond_run`        | `false` | Run targeted DIAMOND `blastp`.                                   |
| `--psortb_run`         | `false` | Run PSORTb subcellular localization.                             |
| `--tmbed_run`          | `false` | Run TMbed transmembrane & signal peptide prediction.             |
| `--foldseek_run`       | `false` | Run Foldseek + ProstT5 structural homology search.               |
| `--mmseqs_cluster_run` | `false` | Run cohort-wide MMseqs2 protein clustering.                      |
| `--protein_merge_run`  | `true`  | Merge Bakta & enabled protein classifiers into unified TSV.      |
| `--multiqc_run`        | `true`  | Generate unified MultiQC HTML cohort report.                     |

## Module toggles

| Parameter              | Default | Description                                                      |
| ---------------------- | ------- | ---------------------------------------------------------------- |
| `--quast_run`          | `true`  | Run QUAST assembly QC.                                           |
| `--checkm2_run`        | `false` | Run CheckM2 completeness & contamination estimation.             |
| `--gunc_run`           | `false` | Run GUNC chimerism check.                                        |
| `--busco_run`          | `false` | Run BUSCO lineage completeness (`--busco_mode genome/proteins`). |
| `--gtdbtk_run`         | `false` | Run GTDB-Tk taxonomic classification.                            |
| `--skani_run`          | `false` | Run skani pairwise ANI (and optional DB search).                 |
| `--bakta_run`          | `true`  | Run Bakta structural annotation.                                 |
| `--eggnog_run`         | `true`  | Run eggNOG-mapper functional annotation.                         |
| `--interproscan_run`   | `false` | Run InterProScan domain/signature annotation.                    |
| `--kofamscan_run`      | `false` | Run KOfamScan KEGG Orthology assignment.                         |
| `--hmmer_run`          | `false` | Run targeted HMMER `hmmsearch`.                                  |
| `--diamond_run`        | `false` | Run targeted DIAMOND `blastp`.                                   |
| `--psortb_run`         | `false` | Run PSORTb subcellular localization.                             |
| `--tmbed_run`          | `false` | Run TMbed transmembrane & signal peptide prediction.             |
| `--foldseek_run`       | `false` | Run Foldseek + ProstT5 structural homology search.               |
| `--mmseqs_cluster_run` | `false` | Run cohort-wide MMseqs2 protein clustering.                      |
| `--protein_merge_run`  | `true`  | Merge Bakta & enabled protein classifiers into unified TSV.      |
| `--multiqc_run`        | `true`  | Generate unified MultiQC HTML cohort report.                     |

## Generic options

| Parameter            | Default | Description                                         |
| -------------------- | ------- | --------------------------------------------------- |
| `--publish_dir_mode` | `copy`  | Method used to save pipeline results to output dir. |
| `--monochrome_logs`  | `false` | Disable coloured log output.                        |
| `--help`             | `false` | Display help text (`--helpFull` for all options).   |
| `--version`          | `false` | Display version and exit.                           |
