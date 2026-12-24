/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    ASSEMBLY_QC subworkflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Assembly contiguity QC (QUAST), completeness/contamination (CheckM2, BUSCO),
    and chimerism detection (GUNC).
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { QUAST                    } from '../../../modules/nf-core/quast/main'
include { CHECKM2_DATABASEDOWNLOAD } from '../../../modules/nf-core/checkm2/databasedownload/main'
include { CHECKM2_PREDICT          } from '../../../modules/nf-core/checkm2/predict/main'
include { GUNC_DOWNLOADDB          } from '../../../modules/nf-core/gunc/downloaddb/main'
include { GUNC_RUN                 } from '../../../modules/nf-core/gunc/run/main'
include { BUSCO_BUSCO              } from '../../../modules/nf-core/busco/busco/main'

def resolveExistingCheckm2Db(String baseDir) {
    def found = file("${baseDir}").listFiles()?.find { f -> f.name.endsWith('.dmnd') }
    return found
}

def resolveExistingGuncDb(String baseDir) {
    def found = file("${baseDir}").listFiles()?.find { f -> f.name.endsWith('.dmnd') }
    return found
}

workflow ASSEMBLY_QC {
    take:
    ch_samples // channel: [ val(meta), path(fasta) ]

    main:
    ch_quast_results     = channel.empty()
    ch_quast_tsv         = channel.empty()
    ch_checkm2_tsv       = channel.empty()
    ch_gunc_tsv          = channel.empty()
    ch_busco_summary_txt = channel.empty()
    ch_busco_batch       = channel.empty()

    // ── QUAST ───────────────────────────────────────────────────────────────
    if (params.quast_run) {
        QUAST(
            ch_samples,
            [[id: 'no_ref'], []],
            [[id: 'no_gff'], []]
        )
        ch_quast_results = QUAST.out.results
        ch_quast_tsv     = QUAST.out.tsv
    }

    // ── CheckM2 ─────────────────────────────────────────────────────────────
    if (params.checkm2_run) {
        def cached_checkm2_db = (!params.checkm2_db && params.checkm2_db_dir)
            ? resolveExistingCheckm2Db(params.checkm2_db_dir.toString())
            : null

        if (params.checkm2_db) {
            ch_checkm2_db = channel.fromPath(params.checkm2_db, checkIfExists: true)
                .map { db -> [[id: 'checkm2_db'], db] }
                .first()
        } else if (cached_checkm2_db) {
            log.info "Using cached CheckM2 database at: ${cached_checkm2_db}"
            ch_checkm2_db = channel.fromPath(cached_checkm2_db, checkIfExists: true)
                .map { db -> [[id: 'checkm2_db'], db] }
                .first()
        } else {
            CHECKM2_DATABASEDOWNLOAD(14897628)
            ch_checkm2_db = CHECKM2_DATABASEDOWNLOAD.out.database.first()
        }

        CHECKM2_PREDICT(ch_samples, ch_checkm2_db)
        ch_checkm2_tsv = CHECKM2_PREDICT.out.checkm2_tsv
    }

    // ── GUNC ────────────────────────────────────────────────────────────────
    if (params.gunc_run) {
        def cached_gunc_db = (!params.gunc_db && params.gunc_db_dir)
            ? resolveExistingGuncDb(params.gunc_db_dir.toString())
            : null

        if (params.gunc_db) {
            ch_gunc_db = channel.fromPath(params.gunc_db, checkIfExists: true).first()
        } else if (cached_gunc_db) {
            log.info "Using cached GUNC database at: ${cached_gunc_db}"
            ch_gunc_db = channel.fromPath(cached_gunc_db, checkIfExists: true).first()
        } else {
            GUNC_DOWNLOADDB(params.gunc_db_type)
            ch_gunc_db = GUNC_DOWNLOADDB.out.db.first()
        }

        GUNC_RUN(ch_samples, ch_gunc_db)
        ch_gunc_tsv = GUNC_RUN.out.maxcss_level_tsv
    }

    // ── BUSCO (genome mode) ─────────────────────────────────────────────────
    if (params.busco_run && params.busco_mode == 'genome') {
        def ch_busco_db = params.busco_db
            ? file(params.busco_db, checkIfExists: true)
            : (params.busco_db_dir && file(params.busco_db_dir.toString()).exists()
                ? file(params.busco_db_dir.toString())
                : [])

        BUSCO_BUSCO(
            ch_samples,
            'genome',
            params.busco_lineage,
            ch_busco_db,
            [],
            true
        )
        ch_busco_summary_txt = BUSCO_BUSCO.out.short_summaries_txt
        ch_busco_batch       = BUSCO_BUSCO.out.batch_summary
    }

    emit:
    quast_results     = ch_quast_results
    quast_tsv         = ch_quast_tsv
    checkm2_tsv       = ch_checkm2_tsv
    gunc_tsv          = ch_gunc_tsv
    busco_summary_txt = ch_busco_summary_txt
    busco_batch       = ch_busco_batch
}
