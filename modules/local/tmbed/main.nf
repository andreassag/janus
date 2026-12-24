process TMBED {
    tag "${meta.id}"
    label 'process_medium'

    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'docker://interpro/tmbed:1.0.2' :
        'docker.io/interpro/tmbed:1.0.2' }"

    input:
    tuple val(meta), path(fasta)
    path model_dir

    output:
    tuple val(meta), path("${prefix}.tmbed.pred"), emit: pred
    tuple val("${task.process}"), val('tmbed'), eval("python -c \"import importlib.metadata; print(importlib.metadata.version('tmbed'))\" 2>/dev/null || echo '1.0.2'"), topic: versions, emit: versions_tmbed

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    def model_opt = model_dir ? "--model-dir ${model_dir}" : ''
    """
    tmbed predict \\
        -f ${fasta} \\
        -p ${prefix}.tmbed.pred \\
        --out-format 0 \\
        ${model_opt} \\
        ${args}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.tmbed.pred
    """
}
