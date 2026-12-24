# Output

The pipeline produces the following output directory structure:

```text
results/
├── quast/
│   └── <sample>/                           # QUAST assembly QC reports
├── checkm2/
│   └── <sample>/                           # CheckM2 completeness & contamination (opt-in)
├── gunc/
│   └── <sample>/                           # GUNC chimerism results (opt-in)
├── busco/
│   └── <sample>/                           # BUSCO lineage completeness (opt-in)
├── gtdbtk/
│   └── <sample>/                           # GTDB-Tk taxonomic classification (opt-in)
├── skani/                                  # skani pairwise ANI & optional search (opt-in)
├── bakta/
│   └── <sample>/                           # Full Bakta output per sample
├── eggnog/
│   └── <sample>/                           # eggNOG-mapper output per sample
├── interproscan/
│   └── <sample>/                           # InterProScan domains & signatures (opt-in)
├── kofamscan/
│   └── <sample>/                           # KOfamScan KEGG Orthology assignments (opt-in)
├── hmmer/
│   └── <sample>/                           # HMMER hmmsearch results (opt-in)
├── diamond/
│   └── <sample>/                           # DIAMOND blastp results (opt-in)
├── psortb/
│   └── <sample>/                           # PSORTb subcellular localization (opt-in)
├── tmbed/
│   └── <sample>/                           # TMbed transmembrane & signal peptide topology (opt-in)
├── foldseek/
│   └── <sample>/                           # Foldseek + ProstT5 structural search (opt-in)
├── mmseqs_cluster/                         # Cohort-wide MMseqs2 protein clusters (opt-in)
├── protein_annotations/
│   └── <sample>/
│       └── <prefix>.protein_annotations.tsv # Unified per-protein annotation table
├── multiqc/
│   └── multiqc_report.html                 # Unified MultiQC cohort report
└── pipeline_info/
    ├── execution_timeline.html
    ├── execution_report.html
    ├── execution_trace.txt
    ├── pipeline_dag.html
    └── software_versions.yml
```

## bakta/

Full Bakta annotation output for each sample. Which annotation features are run is controlled by the skip flags in
`conf/advanced.config`.

## eggnog/

When `--eggnog_run true` (default), eggNOG-mapper runs on Bakta-generated protein FASTA files (`*.faa`) for each sample
using the diamond search mode. The annotations are written as `*.emapper.*` files under each sample directory.

## pipeline_info/

Nextflow execution reports: timeline, resource usage, trace log, and DAG visualization.
