process FOLDSEEK_DOWNLOADPROSTT5 {
    tag "prostt5"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/foldseek:10.941cd33--h5021889_1' :
        'quay.io/biocontainers/foldseek:10.941cd33--h5021889_1' }"

    output:
    path "prostt5_weights/", emit: db
    tuple val("${task.process}"), val('foldseek'), eval("foldseek version"), topic: versions, emit: versions_foldseek

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    """
    mkdir -p prostt5_weights tmp
    foldseek databases ProstT5 prostt5_weights/prostt5 tmp --threads ${task.cpus} ${args}
    rm -rf tmp
    """

    stub:
    """
    mkdir -p prostt5_weights/prostt5
    touch prostt5_weights/prostt5/config.json
    """
}
