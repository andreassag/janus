process MULTIQC_CUSTOM_TABLES {
    tag "multiqc_custom"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/c8/c8e346f4f6080eadf1253505e6ff09ef004454fc18e8d672006fd7b222cc412e/data' :
        'community.wave.seqera.io/library/multiqc:1.35--c17fb751507e9dfc' }"

    input:
    path protein_summaries, stageAs: 'protein_summaries/*'

    output:
    path "protein_classification_mqc.tsv", emit: protein_mqc, optional: true
    tuple val("${task.process}"), val('python'), eval("python3 --version | sed 's/Python //'"), topic: versions, emit: versions_python

    when:
    task.ext.when == null || task.ext.when

    script:
    """
    build_multiqc_custom_tables.py \\
        --protein-summaries protein_summaries/*.tsv \\
        --out-protein-mqc protein_classification_mqc.tsv
    """

    stub:
    """
    printf "# id: 'janus_protein_classification'\\n# plot_type: 'table'\\nsample\\ttotal_cds\\n" > protein_classification_mqc.tsv
    """
}
