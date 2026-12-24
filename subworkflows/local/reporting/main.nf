/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    REPORTING subworkflow
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Collects software versions, builds MultiQC custom-content tables, and generates
    the unified MultiQC HTML cohort report.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { MULTIQC_CUSTOM_TABLES } from '../../../modules/local/multiqccustomtables/main'
include { MULTIQC               } from '../../../modules/nf-core/multiqc/main'

workflow REPORTING {
    take:
    ch_quast_results     // channel: [ val(meta), path(results) ]
    ch_checkm2_tsv       // channel: [ val(meta), path(tsv) ]
    ch_busco_summary_txt // channel: [ val(meta), path(txt) ]
    ch_gtdbtk_summary    // channel: [ val(meta), path(tsv) ]
    ch_bakta_txt         // channel: [ val(meta), path(txt) ]
    ch_protein_summary   // channel: path(summary_tsv)

    main:
    // ── Collect software versions ───────────────────────────────────────────
    ch_versions_yaml = channel.topic('versions')
        .toList()
        .map { entries ->
            def grouped = [:].withDefault { [:] }
            entries.each { proc, tool, ver ->
                def procName = proc.toString().tokenize(':').last()
                grouped[procName][tool.toString()] = (ver ?: 'unknown').toString().trim()
            }
            grouped['Workflow'] = [
                (workflow.manifest.name): workflow.manifest.version.toString(),
                'Nextflow'              : workflow.nextflow.version.toString()
            ]
            grouped
                .sort { a, b -> a.key <=> b.key }
                .collect { procName, tools ->
                    def toolLines = tools
                        .sort { a, b -> a.key <=> b.key }
                        .collect { tool, ver -> "  ${tool}: \"${ver}\"" }
                        .join('\n')
                    "${procName}:\n${toolLines}\n"
                }
                .join('')
        }

    ch_software_versions = ch_versions_yaml
        .collectFile(name: 'software_versions.yml', storeDir: "${params.outdir}/pipeline_info", newLine: false)

    ch_software_versions_mqc = ch_versions_yaml
        .collectFile(name: 'software_versions_mqc.yml', newLine: false)

    // ── MultiQC ─────────────────────────────────────────────────────────────
    ch_multiqc_report = channel.empty()
    ch_multiqc_data   = channel.empty()

    if (params.multiqc_run) {
        ch_protein_mqc = channel.empty()
        if (params.bakta_run && params.protein_merge_run) {
            MULTIQC_CUSTOM_TABLES(ch_protein_summary.collect())
            ch_protein_mqc = MULTIQC_CUSTOM_TABLES.out.protein_mqc
        }

        ch_multiqc_files = channel.empty()
            .mix(ch_quast_results.map { _meta, res -> res })
            .mix(ch_checkm2_tsv.map { _meta, tsv -> tsv })
            .mix(ch_busco_summary_txt.map { _meta, txt -> txt })
            .mix(ch_gtdbtk_summary.map { _meta, tsv -> tsv })
            .mix(ch_bakta_txt.map { _meta, txt -> txt })
            .mix(ch_protein_mqc)
            .mix(ch_software_versions_mqc)
            .collect()
            .ifEmpty([])

        ch_multiqc_config = params.multiqc_config
            ? file(params.multiqc_config, checkIfExists: true)
            : file("${projectDir}/assets/multiqc_config.yml", checkIfExists: true)

        ch_multiqc_in = ch_multiqc_files.map { files ->
            [[id: 'multiqc'], files, ch_multiqc_config, [], [], []]
        }

        MULTIQC(ch_multiqc_in)
        ch_multiqc_report = MULTIQC.out.report
        ch_multiqc_data   = MULTIQC.out.data
    }

    emit:
    versions       = ch_software_versions
    multiqc_report = ch_multiqc_report
    multiqc_data   = ch_multiqc_data
}
