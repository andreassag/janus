/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    GENOME_ANNOTATION subworkflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Structural and core genome annotation with Bakta, plus optional BUSCO proteins mode.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { BAKTA_BAKTA           } from '../../../modules/nf-core/bakta/bakta/main'
include { BAKTA_BAKTADBDOWNLOAD } from '../../../modules/nf-core/bakta/baktadbdownload/main'
include { BUSCO_BUSCO           } from '../../../modules/nf-core/busco/busco/main'

def resolveExistingBaktaDb(String baseDir, String dbType) {
    def candidates = dbType == 'light'
        ? [file("${baseDir}/db-light"), file("${baseDir}/db"), file(baseDir)]
        : [file("${baseDir}/db"), file(baseDir)]
    return candidates.find { dir -> file("${dir}/bakta.db").exists() }
}

workflow GENOME_ANNOTATION {
    take:
    ch_samples // channel: [ val(meta), path(fasta) ]

    main:
    ch_bakta_embl             = channel.empty()
    ch_bakta_faa              = channel.empty()
    ch_bakta_ffn              = channel.empty()
    ch_bakta_fna              = channel.empty()
    ch_bakta_gbff             = channel.empty()
    ch_bakta_gff              = channel.empty()
    ch_bakta_hypotheticals_tsv = channel.empty()
    ch_bakta_hypotheticals_faa = channel.empty()
    ch_bakta_tsv              = channel.empty()
    ch_bakta_txt              = channel.empty()
    ch_bakta_json             = channel.empty()
    ch_busco_summary_txt      = channel.empty()
    ch_busco_batch            = channel.empty()

    if (params.bakta_run) {
        def cached_bakta_db = (!params.bakta_db && params.bakta_db_dir)
            ? resolveExistingBaktaDb(params.bakta_db_dir.toString(), params.bakta_db_type.toString())
            : null

        if (params.bakta_db) {
            ch_bakta_db = channel.fromPath(params.bakta_db, checkIfExists: true).first()
        } else if (cached_bakta_db) {
            log.info "Using cached Bakta database at: ${cached_bakta_db}"
            ch_bakta_db = channel.fromPath(cached_bakta_db, checkIfExists: true).first()
        } else {
            BAKTA_BAKTADBDOWNLOAD()
            ch_bakta_db = BAKTA_BAKTADBDOWNLOAD.out.db
        }

        ch_proteins    = params.bakta_proteins ? file(params.bakta_proteins, checkIfExists: true) : []
        ch_prodigal_tf = params.bakta_prodigal_tf ? file(params.bakta_prodigal_tf, checkIfExists: true) : []
        ch_regions     = params.bakta_regions ? file(params.bakta_regions, checkIfExists: true) : []
        ch_hmms        = params.bakta_hmms ? file(params.bakta_hmms, checkIfExists: true) : []

        BAKTA_BAKTA(
            ch_samples,
            ch_bakta_db,
            ch_proteins,
            ch_prodigal_tf,
            ch_regions,
            ch_hmms
        )

        ch_bakta_embl             = BAKTA_BAKTA.out.embl
        ch_bakta_faa              = BAKTA_BAKTA.out.faa
        ch_bakta_ffn              = BAKTA_BAKTA.out.ffn
        ch_bakta_fna              = BAKTA_BAKTA.out.fna
        ch_bakta_gbff             = BAKTA_BAKTA.out.gbff
        ch_bakta_gff              = BAKTA_BAKTA.out.gff
        ch_bakta_hypotheticals_tsv = BAKTA_BAKTA.out.hypotheticals_tsv
        ch_bakta_hypotheticals_faa = BAKTA_BAKTA.out.hypotheticals_faa
        ch_bakta_tsv              = BAKTA_BAKTA.out.tsv
        ch_bakta_txt              = BAKTA_BAKTA.out.txt
        ch_bakta_json             = BAKTA_BAKTA.out.json

        if (params.busco_run && params.busco_mode == 'proteins') {
            def ch_busco_db = params.busco_db
                ? file(params.busco_db, checkIfExists: true)
                : (params.busco_db_dir && file(params.busco_db_dir.toString()).exists()
                    ? file(params.busco_db_dir.toString())
                    : [])

            BUSCO_BUSCO(
                ch_bakta_faa,
                'proteins',
                params.busco_lineage,
                ch_busco_db,
                [],
                true
            )
            ch_busco_summary_txt = BUSCO_BUSCO.out.short_summaries_txt
            ch_busco_batch       = BUSCO_BUSCO.out.batch_summary
        }
    }

    emit:
    bakta_embl              = ch_bakta_embl
    bakta_faa               = ch_bakta_faa
    bakta_ffn               = ch_bakta_ffn
    bakta_fna               = ch_bakta_fna
    bakta_gbff              = ch_bakta_gbff
    bakta_gff               = ch_bakta_gff
    bakta_hypotheticals_tsv = ch_bakta_hypotheticals_tsv
    bakta_hypotheticals_faa = ch_bakta_hypotheticals_faa
    bakta_tsv               = ch_bakta_tsv
    bakta_txt               = ch_bakta_txt
    bakta_json              = ch_bakta_json
    busco_summary_txt       = ch_busco_summary_txt
    busco_batch             = ch_busco_batch
}
