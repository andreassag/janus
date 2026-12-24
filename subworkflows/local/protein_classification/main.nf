/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    PROTEIN_CLASSIFICATION subworkflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Functional, domain, localization, topology, structure, and clustering analysis
    on Bakta-predicted proteomes, plus unified per-protein annotation merging.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { EGGNOG_DOWNLOADDATABASE    } from '../../../modules/local/eggnogdownloaddatabase/main'
include { EGGNOGMAPPER               } from '../../../modules/nf-core/eggnogmapper/main'
include { INTERPROSCAN               } from '../../../modules/nf-core/interproscan/main'
include { KOFAMSCAN_DOWNLOADDATABASE } from '../../../modules/local/kofamscandownloaddatabase/main'
include { KOFAMSCAN                  } from '../../../modules/nf-core/kofamscan/main'
include { HMMER_HMMSEARCH            } from '../../../modules/nf-core/hmmer/hmmsearch/main'
include { DIAMOND_BLASTP             } from '../../../modules/nf-core/diamond/blastp/main'
include { PSORTB                     } from '../../../modules/local/psortb/main'
include { TMBED                      } from '../../../modules/local/tmbed/main'
include { FOLDSEEK_DOWNLOADPROSTT5   } from '../../../modules/local/foldseekdownloadprostt5/main'
include { FOLDSEEK_EASYSEARCH        } from '../../../modules/local/foldseekeasysearch/main'
include { MMSEQS_PROTEINCLUSTER      } from '../../../modules/local/mmseqsproteincluster/main'
include { PROTEIN_ANNOTATION_MERGE   } from '../../../modules/local/proteinannotationmerge/main'

def resolveExistingEggnogDb(String baseDir) {
    def candidates = [file("${baseDir}/eggnog_data"), file(baseDir)]
    return candidates.find { dir -> file("${dir}/eggnog.db").exists() }
}

def resolveExistingKofamscanDb(String baseDir) {
    def candidates = [file("${baseDir}/kofamscan_db"), file(baseDir)]
    return candidates.find { dir -> file("${dir}/ko_list").exists() && file("${dir}/profiles").exists() }
}

def resolveExistingProstT5(String baseDir) {
    def candidates = [file("${baseDir}/prostt5_weights"), file(baseDir)]
    return candidates.find { dir -> dir.exists() && (file("${dir}/prostt5").exists() || file("${dir}/config.json").exists()) }
}

workflow PROTEIN_CLASSIFICATION {
    take:
    ch_bakta_faa              // channel: [ val(meta), path(faa) ]
    ch_bakta_hypotheticals_faa // channel: [ val(meta), path(hypotheticals_faa) ]
    ch_bakta_tsv              // channel: [ val(meta), path(tsv) ]

    main:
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

    // ── eggNOG-mapper ───────────────────────────────────────────────────────
    if (params.eggnog_run) {
        def cached_eggnog_db = (!params.eggnog_db && params.eggnog_db_dir)
            ? resolveExistingEggnogDb(params.eggnog_db_dir.toString())
            : null

        if (params.eggnog_db) {
            ch_eggnog_db = channel.fromPath(params.eggnog_db, checkIfExists: true).first()
        } else if (cached_eggnog_db) {
            log.info "Using cached eggNOG database at: ${cached_eggnog_db}"
            ch_eggnog_db = channel.fromPath(cached_eggnog_db, checkIfExists: true).first()
        } else {
            EGGNOG_DOWNLOADDATABASE()
            ch_eggnog_db = EGGNOG_DOWNLOADDATABASE.out.db
        }

        ch_search_mode_db = channel.value([
            params.eggnog_search_mode,
            params.eggnog_dmnd_db ? file(params.eggnog_dmnd_db, checkIfExists: true) : []
        ])

        EGGNOGMAPPER(ch_bakta_faa, ch_search_mode_db, ch_eggnog_db)
        ch_eggnog_annotations = EGGNOGMAPPER.out.annotations
        ch_eggnog_orthologs   = EGGNOGMAPPER.out.orthologs
        ch_eggnog_hits        = EGGNOGMAPPER.out.hits
    }

    // ── InterProScan ────────────────────────────────────────────────────────
    if (params.interproscan_run) {
        ch_ipr_db = channel.fromPath(params.interproscan_db, checkIfExists: true).first()
        INTERPROSCAN(ch_bakta_faa, ch_ipr_db)
        ch_interproscan_tsv = INTERPROSCAN.out.tsv
    }

    // ── KOfamScan ───────────────────────────────────────────────────────────
    if (params.kofamscan_run) {
        def cached_kofam_db = (!params.kofamscan_db && params.kofamscan_db_dir)
            ? resolveExistingKofamscanDb(params.kofamscan_db_dir.toString())
            : null

        if (params.kofamscan_db) {
            ch_kofam_db = channel.fromPath(params.kofamscan_db, checkIfExists: true).first()
        } else if (cached_kofam_db) {
            log.info "Using cached KOfamScan database at: ${cached_kofam_db}"
            ch_kofam_db = channel.fromPath(cached_kofam_db, checkIfExists: true).first()
        } else {
            KOFAMSCAN_DOWNLOADDATABASE()
            ch_kofam_db = KOFAMSCAN_DOWNLOADDATABASE.out.db
        }

        ch_kofam_profiles = ch_kofam_db.map { db -> file("${db}/profiles") }
        ch_kofam_ko_list  = ch_kofam_db.map { db -> file("${db}/ko_list") }

        KOFAMSCAN(ch_bakta_faa, ch_kofam_profiles, ch_kofam_ko_list)
        ch_kofamscan_tsv = KOFAMSCAN.out.tsv
    }

    // ── Targeted HMMER hmmsearch ────────────────────────────────────────────
    if (params.hmmer_run) {
        def hmmer_source = params.hmmer_input == 'hypotheticals' ? ch_bakta_hypotheticals_faa : ch_bakta_faa
        def hmm_file     = file(params.hmmer_hmm, checkIfExists: true)
        ch_hmmer_in      = hmmer_source.map { meta, faa -> [meta, hmm_file, faa, false, true, false] }
        HMMER_HMMSEARCH(ch_hmmer_in)
        ch_hmmer_tbl = HMMER_HMMSEARCH.out.target_summary
    }

    // ── Targeted DIAMOND blastp ─────────────────────────────────────────────
    if (params.diamond_run) {
        def diamond_source = params.diamond_input == 'hypotheticals' ? ch_bakta_hypotheticals_faa : ch_bakta_faa
        ch_diamond_db      = channel.fromPath(params.diamond_db, checkIfExists: true)
            .map { db -> [[id: 'diamond_db'], db] }
            .first()
        DIAMOND_BLASTP(diamond_source, ch_diamond_db, 6, '')
        ch_diamond_txt = DIAMOND_BLASTP.out.txt
    }

    // ── PSORTb subcellular localization ─────────────────────────────────────
    if (params.psortb_run) {
        ch_psortb_in = ch_bakta_faa
            .map { meta, faa ->
                def g = meta.gram ?: '?'
                def resolved = g == '?' ? params.psortb_default_gram : g
                def flag = resolved == '+' ? '-p' : (resolved == '-' ? '-n' : (resolved == 'a' ? '-a' : null))
                return [meta, faa, flag]
            }
            .filter { _meta, _faa, flag -> flag != null }

        PSORTB(ch_psortb_in)
        ch_psortb_tsv = PSORTB.out.tsv
    }

    // ── TMbed membrane topology & signal peptides ───────────────────────────
    if (params.tmbed_run) {
        def tmbed_source = params.tmbed_input == 'hypotheticals' ? ch_bakta_hypotheticals_faa : ch_bakta_faa
        ch_tmbed_model   = params.tmbed_model_dir ? file(params.tmbed_model_dir, checkIfExists: true) : []
        TMBED(tmbed_source, ch_tmbed_model)
        ch_tmbed_pred = TMBED.out.pred
    }

    // ── Foldseek + ProstT5 structure-based remote homology ──────────────────
    if (params.foldseek_run) {
        def cached_prostt5 = (!params.foldseek_prostt5_model && params.foldseek_prostt5_dir)
            ? resolveExistingProstT5(params.foldseek_prostt5_dir.toString())
            : null

        if (params.foldseek_prostt5_model) {
            ch_prostt5 = channel.fromPath(params.foldseek_prostt5_model, checkIfExists: true).first()
        } else if (cached_prostt5) {
            log.info "Using cached ProstT5 weights at: ${cached_prostt5}"
            ch_prostt5 = channel.fromPath(cached_prostt5, checkIfExists: true).first()
        } else {
            FOLDSEEK_DOWNLOADPROSTT5()
            ch_prostt5 = FOLDSEEK_DOWNLOADPROSTT5.out.db
        }

        def foldseek_source = params.foldseek_input == 'hypotheticals' ? ch_bakta_hypotheticals_faa : ch_bakta_faa
        ch_foldseek_db      = channel.fromPath(params.foldseek_db, checkIfExists: true).first()

        FOLDSEEK_EASYSEARCH(foldseek_source, ch_prostt5, ch_foldseek_db)
        ch_foldseek_tsv = FOLDSEEK_EASYSEARCH.out.tsv
    }

    // ── MMseqs2 cross-sample protein family clustering ──────────────────────
    if (params.mmseqs_cluster_run) {
        ch_mmseqs_inputs = ch_bakta_faa
            .toSortedList { a, b -> a[0].id <=> b[0].id }
            .multiMap { items ->
                ids:   items.collect { item -> item[0].id }
                fasta: items.collect { item -> item[1] }
            }

        MMSEQS_PROTEINCLUSTER(ch_mmseqs_inputs.ids, ch_mmseqs_inputs.fasta)
        ch_mmseqs_rep_fasta   = MMSEQS_PROTEINCLUSTER.out.rep_fasta
        ch_mmseqs_cluster_tsv = MMSEQS_PROTEINCLUSTER.out.cluster_tsv
    }

    // ── Unified per-protein annotation merge ────────────────────────────────
    if (params.protein_merge_run) {
        ch_eggnog_keyed    = ch_eggnog_annotations.map { m, f -> [m.id, f] }
        ch_ipr_keyed       = ch_interproscan_tsv.map { m, f -> [m.id, f] }
        ch_kofam_keyed     = ch_kofamscan_tsv.map { m, f -> [m.id, f] }
        ch_hmmer_keyed     = ch_hmmer_tbl.map { m, f -> [m.id, f] }
        ch_diamond_keyed   = ch_diamond_txt.map { m, f -> [m.id, f] }
        ch_psortb_keyed    = ch_psortb_tsv.map { m, f -> [m.id, f] }
        ch_tmbed_keyed     = ch_tmbed_pred.map { m, f -> [m.id, f] }
        ch_foldseek_keyed  = ch_foldseek_tsv.map { m, f -> [m.id, f] }

        ch_merge_in = ch_bakta_tsv
            .map { meta, tsv -> [meta.id, meta, tsv] }
            .join(ch_eggnog_keyed, remainder: true)
            .join(ch_ipr_keyed, remainder: true)
            .join(ch_kofam_keyed, remainder: true)
            .join(ch_hmmer_keyed, remainder: true)
            .join(ch_diamond_keyed, remainder: true)
            .join(ch_psortb_keyed, remainder: true)
            .join(ch_tmbed_keyed, remainder: true)
            .join(ch_foldseek_keyed, remainder: true)
            .filter { item -> item[1] != null }
            .map { _id, meta, tsv, egg, ipr, kof, hmm, dia, pso, tmb, fsk ->
                [
                    meta,
                    tsv,
                    egg ?: [],
                    ipr ?: [],
                    kof ?: [],
                    hmm ?: [],
                    dia ?: [],
                    pso ?: [],
                    tmb ?: [],
                    fsk ?: []
                ]
            }

        ch_mmseqs_for_merge = params.mmseqs_cluster_run ? ch_mmseqs_cluster_tsv.first() : []
        PROTEIN_ANNOTATION_MERGE(ch_merge_in, ch_mmseqs_for_merge)
        ch_protein_tsv     = PROTEIN_ANNOTATION_MERGE.out.tsv
        ch_protein_summary = PROTEIN_ANNOTATION_MERGE.out.summary
    }

    emit:
    eggnog_annotations = ch_eggnog_annotations
    eggnog_orthologs   = ch_eggnog_orthologs
    eggnog_hits        = ch_eggnog_hits
    interproscan_tsv   = ch_interproscan_tsv
    kofamscan_tsv      = ch_kofamscan_tsv
    hmmer_tbl          = ch_hmmer_tbl
    diamond_txt        = ch_diamond_txt
    psortb_tsv         = ch_psortb_tsv
    tmbed_pred         = ch_tmbed_pred
    foldseek_tsv       = ch_foldseek_tsv
    mmseqs_rep_fasta   = ch_mmseqs_rep_fasta
    mmseqs_cluster_tsv = ch_mmseqs_cluster_tsv
    protein_tsv        = ch_protein_tsv
    protein_summary    = ch_protein_summary
}
