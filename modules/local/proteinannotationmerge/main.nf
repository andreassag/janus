process PROTEIN_ANNOTATION_MERGE {
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/c8/c8e346f4f6080eadf1253505e6ff09ef004454fc18e8d672006fd7b222cc412e/data' :
        'community.wave.seqera.io/library/multiqc:1.35--c17fb751507e9dfc' }"

    input:
    tuple val(meta), path(bakta_tsv, stageAs: 'inputs/bakta.tsv'), path(eggnog, stageAs: 'inputs/eggnog.tsv'), path(interproscan, stageAs: 'inputs/interproscan.tsv'), path(kofamscan, stageAs: 'inputs/kofamscan.tsv.gz'), path(hmmer, stageAs: 'inputs/hmmer.tbl.gz'), path(diamond, stageAs: 'inputs/diamond.tsv'), path(psortb, stageAs: 'inputs/psortb.tsv'), path(tmbed, stageAs: 'inputs/tmbed.pred'), path(foldseek, stageAs: 'inputs/foldseek.tsv')
    path mmseqs_cluster_tsv, stageAs: 'inputs/mmseqs_cluster.tsv'

    output:
    tuple val(meta), path("${prefix}.protein_annotations.tsv"), emit: tsv
    path "${prefix}.protein_summary.tsv"                      , emit: summary
    tuple val("${task.process}"), val('python'), eval("python3 --version | sed 's/Python //'"), topic: versions, emit: versions_python

    when:
    task.ext.when == null || task.ext.when

    script:
    prefix = task.ext.prefix ?: "${meta.id}"
    def eggnog_opt       = eggnog       ? "--eggnog ${eggnog}"             : ''
    def interpro_opt     = interproscan ? "--interproscan ${interproscan}" : ''
    def kofam_opt        = kofamscan    ? "--kofamscan ${kofamscan}"       : ''
    def hmmer_opt        = hmmer        ? "--hmmer ${hmmer}"               : ''
    def diamond_opt      = diamond      ? "--diamond ${diamond}"           : ''
    def psortb_opt       = psortb       ? "--psortb ${psortb}"             : ''
    def tmbed_opt        = tmbed        ? "--tmbed ${tmbed}"               : ''
    def foldseek_opt     = foldseek     ? "--foldseek ${foldseek}"         : ''
    def mmseqs_opt       = mmseqs_cluster_tsv ? "--mmseqs ${mmseqs_cluster_tsv}" : ''
    """
    merge_protein_annotations.py \\
        --sample-id "${meta.id}" \\
        --bakta-tsv "${bakta_tsv}" \\
        ${eggnog_opt} \\
        ${interpro_opt} \\
        ${kofam_opt} \\
        ${hmmer_opt} \\
        ${diamond_opt} \\
        ${psortb_opt} \\
        ${tmbed_opt} \\
        ${foldseek_opt} \\
        ${mmseqs_opt} \\
        --out-tsv "${prefix}.protein_annotations.tsv" \\
        --out-summary "${prefix}.protein_summary.tsv"
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    printf "locus_tag\\tsequence_id\\ttype\\tstart\\tstop\\tstrand\\tgene\\tproduct\\tdbxrefs\\n" > ${prefix}.protein_annotations.tsv
    printf "sample\\ttotal_cds\\tbakta_annotated\\teggnog_annotated\\tinterpro_annotated\\tkofam_annotated\\thmmer_annotated\\tdiamond_annotated\\tpsortb_annotated\\ttmbed_annotated\\tfoldseek_annotated\\tmmseqs_clustered\\n${meta.id}\\t0\\t0\\t0\\t0\\t0\\t0\\t0\\t0\\t0\\t0\\t0\\n" > ${prefix}.protein_summary.tsv
    """
}
