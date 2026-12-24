process FOLDSEEK_EASYSEARCH {
    tag "${meta.id}"
    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/foldseek:10.941cd33--h5021889_1' :
        'quay.io/biocontainers/foldseek:10.941cd33--h5021889_1' }"

    input:
    tuple val(meta), path(fasta)
    path prostt5_model
    path target_db

    output:
    tuple val(meta), path("${prefix}.foldseek.tsv"), emit: tsv
    tuple val("${task.process}"), val('foldseek'), eval("foldseek version"), topic: versions, emit: versions_foldseek

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    PROSTT5_PATH="${prostt5_model}"
    if [ -d "${prostt5_model}/prostt5" ]; then
        PROSTT5_PATH="${prostt5_model}/prostt5"
    fi

    TARGET_PREFIX="${target_db}"
    if [ -d "${target_db}" ]; then
        DBTYPE_FILE=\$(find -L "${target_db}" -maxdepth 2 -name "*.dbtype" | head -n 1 || true)
        if [ -n "\$DBTYPE_FILE" ]; then
            TARGET_PREFIX="\${DBTYPE_FILE%.dbtype}"
        fi
    fi

    mkdir -p tmp
    foldseek easy-search \\
        ${fasta} \\
        "\$TARGET_PREFIX" \\
        ${prefix}.foldseek.tsv \\
        tmp \\
        --prostt5-model "\$PROSTT5_PATH" \\
        --threads ${task.cpus} \\
        --format-output query,target,fident,alnlen,mismatch,gapopen,qstart,qend,tstart,tend,evalue,bits,alntmscore,lddt,prob \\
        ${args}
    rm -rf tmp
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.foldseek.tsv
    """
}
