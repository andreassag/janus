/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    TAXONOMY_ANI subworkflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Phylogenomic taxonomic classification (GTDB-Tk) and fast ANI comparison (skani).
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { GTDBTK_CLASSIFYWF } from '../../../modules/nf-core/gtdbtk/classifywf/main'
include { SKANI_DIST        } from '../../../modules/nf-core/skani/dist/main'
include { SKANI_SEARCH      } from '../../../modules/nf-core/skani/search/main'

workflow TAXONOMY_ANI {
    take:
    ch_samples // channel: [ val(meta), path(fasta) ]

    main:
    ch_gtdbtk_summary = channel.empty()
    ch_skani_dist     = channel.empty()
    ch_skani_search   = channel.empty()

    // ── GTDB-Tk ─────────────────────────────────────────────────────────────
    if (params.gtdbtk_run) {
        ch_gtdbtk_in = ch_samples.map { meta, fasta ->
            def ext = fasta.name.endsWith('.gz') ? fasta.name.tokenize('.')[-2..-1].join('.') : fasta.extension
            [meta + [fasta_ext: ext], fasta]
        }

        ch_gtdbtk_db = channel.fromPath(params.gtdbtk_db, checkIfExists: true)
            .map { db -> [[id: 'gtdbtk_db'], db] }
            .first()

        GTDBTK_CLASSIFYWF(
            ch_gtdbtk_in,
            ch_gtdbtk_db,
            false
        )
        ch_gtdbtk_summary = GTDBTK_CLASSIFYWF.out.summary
    }

    // ── skani ───────────────────────────────────────────────────────────────
    if (params.skani_run) {
        ch_skani_pairs = ch_samples
            .combine(ch_samples)
            .filter { m1, _f1, m2, _f2 -> m1.id < m2.id }

        SKANI_DIST(
            ch_skani_pairs.map { m1, f1, _m2, _f2 -> [m1, f1] },
            ch_skani_pairs.map { _m1, _f1, m2, f2 -> [m2, f2] }
        )
        ch_skani_dist = SKANI_DIST.out.dist

        if (params.skani_db) {
            ch_skani_db = channel.fromPath(params.skani_db, checkIfExists: true)
                .map { db -> [[id: 'skani_db'], db] }
                .first()
            SKANI_SEARCH(ch_samples, ch_skani_db)
            ch_skani_search = SKANI_SEARCH.out.search
        }
    }

    emit:
    gtdbtk_summary = ch_gtdbtk_summary
    skani_dist     = ch_skani_dist
    skani_search   = ch_skani_search
}
