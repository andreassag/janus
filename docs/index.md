# janus

**janus** is a [Nextflow](https://www.nextflow.io/) pipeline for general-purpose bacterial isolate and MAG
characterization, structural & functional annotation, protein classification, and unified MultiQC reporting.

## Overview

- **Assembly QC & completeness**: QUAST (default on), CheckM2, GUNC, and BUSCO (`genome` or `proteins` mode)
- **Taxonomy & ANI**: GTDB-Tk and skani pairwise ANI / sketch database search
- **Structural & core annotation**: Bakta
- **Proteome-wide classification**: eggNOG-mapper, InterProScan, KOfamScan, HMMER, DIAMOND, PSORTb, TMbed, Foldseek +
  ProstT5, and MMseqs2 cohort clustering
- **Unified protein merge & reporting**: Per-sample `<prefix>.protein_annotations.tsv` + MultiQC HTML cohort report
