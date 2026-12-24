/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    JANUS workflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    General-purpose bacterial isolate and MAG characterization, annotation,
    protein classification, and MultiQC reporting.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { samplesheetToList      } from 'plugin/nf-schema'
include { ASSEMBLY_QC            } from '../subworkflows/local/assembly_qc/main'
include { TAXONOMY_ANI           } from '../subworkflows/local/taxonomy_ani/main'
include { GENOME_ANNOTATION      } from '../subworkflows/local/genome_annotation/main'
include { PROTEIN_CLASSIFICATION } from '../subworkflows/local/protein_classification/main'
include { REPORTING              } from '../subworkflows/local/reporting/main'

def resolveSampleFasta(String rawPath, String inputSheet) {
    def candidates = [
        file(rawPath),
        file("${projectDir}/${rawPath}"),
        file("${file(inputSheet).parent}/${rawPath}")
    ]
    def found = candidates.find { candidate -> candidate.exists() }
    if (!found) {
        error("ERROR: FASTA file not found: ${rawPath}")
    }
    return found
}

def validateJanusParameters() {
    if (!params.input) {
        error("ERROR: An input samplesheet must be provided via --input")
    }

    if (!params.bakta_run) {
        def bakta_dependents = [
            eggnog_run        : params.eggnog_run,
            interproscan_run  : params.interproscan_run,
            kofamscan_run     : params.kofamscan_run,
            hmmer_run         : params.hmmer_run,
            diamond_run       : params.diamond_run,
            psortb_run        : params.psortb_run,
            tmbed_run         : params.tmbed_run,
            foldseek_run      : params.foldseek_run,
            mmseqs_cluster_run: params.mmseqs_cluster_run
        ].findAll { _k, v -> v }.keySet()

        if (bakta_dependents) {
            error("ERROR: Cannot run ${bakta_dependents.join(', ')} when --bakta_run is false.")
        }
        if (params.busco_run && params.busco_mode == 'proteins') {
            error("ERROR: Cannot run BUSCO in 'proteins' mode when --bakta_run is false.")
        }
    }

    if (params.gtdbtk_run && !params.gtdbtk_db) {
        error("ERROR: --gtdbtk_db must be provided when --gtdbtk_run is true.")
    }
    if (params.interproscan_run && !params.interproscan_db) {
        error("ERROR: --interproscan_db must be provided when --interproscan_run is true.")
    }
    if (params.hmmer_run && !params.hmmer_hmm) {
        error("ERROR: --hmmer_hmm must be provided when --hmmer_run is true.")
    }
    if (params.diamond_run && !params.diamond_db) {
        error("ERROR: --diamond_db must be provided when --diamond_run is true.")
    }
    if (params.foldseek_run && !params.foldseek_db) {
        error("ERROR: --foldseek_db must be provided when --foldseek_run is true.")
    }
}

workflow JANUS {

    main:
    validateJanusParameters()

    // ── Parse and validate samplesheet ──────────────────────────────────────
    def ch_samples = channel
        .fromList(samplesheetToList(params.input, "${projectDir}/assets/schema_input.json"))
        .map { meta_in, raw_fasta ->
            def prefix   = (meta_in.prefix && meta_in.prefix.toString().trim()) ? meta_in.prefix.toString().trim() : meta_in.id.toString()
            def gram     = (meta_in.gram && meta_in.gram.toString().trim()) ? meta_in.gram.toString().trim() : '?'
            def complete = meta_in.complete instanceof Boolean
                ? meta_in.complete
                : (meta_in.complete?.toString()?.trim()?.toLowerCase() in ['true', '1', 'yes'])

            def meta  = [id: meta_in.id.toString(), prefix: prefix, gram: gram, complete: complete]
            def fasta = resolveSampleFasta(raw_fasta.toString(), params.input.toString())

            return [meta, fasta]
        }

    // ── Assembly QC & completeness ──────────────────────────────────────────
    ASSEMBLY_QC(ch_samples)

    // ── Taxonomy & ANI ──────────────────────────────────────────────────────
    TAXONOMY_ANI(ch_samples)

    // ── Structural annotation (Bakta) ───────────────────────────────────────
    GENOME_ANNOTATION(ch_samples)

    // ── Protein classification & unified merge ──────────────────────────────
    if (params.bakta_run) {
        PROTEIN_CLASSIFICATION(
            GENOME_ANNOTATION.out.bakta_faa,
            GENOME_ANNOTATION.out.bakta_hypotheticals_faa,
            GENOME_ANNOTATION.out.bakta_tsv
        )
        ch_eggnog_annotations = PROTEIN_CLASSIFICATION.out.eggnog_annotations
        ch_eggnog_orthologs   = PROTEIN_CLASSIFICATION.out.eggnog_orthologs
        ch_eggnog_hits        = PROTEIN_CLASSIFICATION.out.eggnog_hits
        ch_interproscan_tsv   = PROTEIN_CLASSIFICATION.out.interproscan_tsv
        ch_kofamscan_tsv      = PROTEIN_CLASSIFICATION.out.kofamscan_tsv
        ch_hmmer_tbl          = PROTEIN_CLASSIFICATION.out.hmmer_tbl
        ch_diamond_txt        = PROTEIN_CLASSIFICATION.out.diamond_txt
        ch_psortb_tsv         = PROTEIN_CLASSIFICATION.out.psortb_tsv
        ch_tmbed_pred         = PROTEIN_CLASSIFICATION.out.tmbed_pred
        ch_foldseek_tsv       = PROTEIN_CLASSIFICATION.out.foldseek_tsv
        ch_mmseqs_rep_fasta   = PROTEIN_CLASSIFICATION.out.mmseqs_rep_fasta
        ch_mmseqs_cluster_tsv = PROTEIN_CLASSIFICATION.out.mmseqs_cluster_tsv
        ch_protein_tsv        = PROTEIN_CLASSIFICATION.out.protein_tsv
        ch_protein_summary    = PROTEIN_CLASSIFICATION.out.protein_summary
    } else {
        ch_eggnog_annotations = channel.empty()
        ch_eggnog_orthologs   = channel.empty()
        ch_eggnog_hits        = channel.empty()
        ch_interproscan_tsv   = channel.empty()
        ch_kofamscan_tsv      = channel.empty()
        ch_hmmer_tbl          = channel.empty()
        ch_diamond_txt        = channel.empty()
        ch_psortb_tsv         = channel.empty()
        ch_tmbed_pred         = channel.empty()
        ch_foldseek_tsv       = channel.empty()
        ch_mmseqs_rep_fasta   = channel.empty()
        ch_mmseqs_cluster_tsv = channel.empty()
        ch_protein_tsv        = channel.empty()
        ch_protein_summary    = channel.empty()
    }

    // ── Reporting & MultiQC ─────────────────────────────────────────────────
    ch_all_busco_txt = ASSEMBLY_QC.out.busco_summary_txt.mix(GENOME_ANNOTATION.out.busco_summary_txt)

    REPORTING(
        ASSEMBLY_QC.out.quast_results,
        ASSEMBLY_QC.out.checkm2_tsv,
        ch_all_busco_txt,
        TAXONOMY_ANI.out.gtdbtk_summary,
        GENOME_ANNOTATION.out.bakta_txt,
        ch_protein_summary
    )

    emit:
    quast_results           = ASSEMBLY_QC.out.quast_results
    quast_tsv               = ASSEMBLY_QC.out.quast_tsv
    checkm2_tsv             = ASSEMBLY_QC.out.checkm2_tsv
    gunc_tsv                = ASSEMBLY_QC.out.gunc_tsv
    busco_summary_txt       = ch_all_busco_txt
    gtdbtk_summary          = TAXONOMY_ANI.out.gtdbtk_summary
    skani_dist              = TAXONOMY_ANI.out.skani_dist
    skani_search            = TAXONOMY_ANI.out.skani_search
    bakta_embl              = GENOME_ANNOTATION.out.bakta_embl
    bakta_faa               = GENOME_ANNOTATION.out.bakta_faa
    bakta_ffn               = GENOME_ANNOTATION.out.bakta_ffn
    bakta_fna               = GENOME_ANNOTATION.out.bakta_fna
    bakta_gbff              = GENOME_ANNOTATION.out.bakta_gbff
    bakta_gff               = GENOME_ANNOTATION.out.bakta_gff
    bakta_hypotheticals_tsv = GENOME_ANNOTATION.out.bakta_hypotheticals_tsv
    bakta_hypotheticals_faa = GENOME_ANNOTATION.out.bakta_hypotheticals_faa
    bakta_tsv               = GENOME_ANNOTATION.out.bakta_tsv
    bakta_txt               = GENOME_ANNOTATION.out.bakta_txt
    bakta_json              = GENOME_ANNOTATION.out.bakta_json
    eggnog_annotations      = ch_eggnog_annotations
    eggnog_orthologs        = ch_eggnog_orthologs
    eggnog_hits             = ch_eggnog_hits
    interproscan_tsv        = ch_interproscan_tsv
    kofamscan_tsv           = ch_kofamscan_tsv
    hmmer_tbl               = ch_hmmer_tbl
    diamond_txt             = ch_diamond_txt
    psortb_tsv              = ch_psortb_tsv
    tmbed_pred              = ch_tmbed_pred
    foldseek_tsv            = ch_foldseek_tsv
    mmseqs_rep_fasta        = ch_mmseqs_rep_fasta
    mmseqs_cluster_tsv      = ch_mmseqs_cluster_tsv
    protein_annotations     = ch_protein_tsv
    multiqc_report          = REPORTING.out.multiqc_report
    versions                = REPORTING.out.versions
}
