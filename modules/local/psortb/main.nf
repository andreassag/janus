process PSORTB {
    tag "${meta.id}"
    label 'process_medium'

    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'docker://brinkmanlab/psortb_commandline:1.0.2' :
        'brinkmanlab/psortb_commandline:1.0.2' }"

    input:
    tuple val(meta), path(fasta), val(gram_flag)

    output:
    tuple val(meta), path("${prefix}.psortb.tsv"), emit: tsv
    tuple val("${task.process}"), val('psortb'), eval("psort --version 2>&1 | head -n 1 | sed 's/.*version //' || echo '3.0'"), topic: versions, emit: versions_psortb

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    PSORT_BIN=\$(command -v psort || echo /usr/local/psortb/bin/psort)
    "\$PSORT_BIN" \\
        ${gram_flag} \\
        -o terse \\
        ${args} \\
        ${fasta} > ${prefix}.psortb.tsv
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    printf "SeqID\\tLocalization\\tScore\\n" > ${prefix}.psortb.tsv
    """
}
