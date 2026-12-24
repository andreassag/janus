process KOFAMSCAN_DOWNLOADDATABASE {
    tag "kofamscan_db"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/98/98c22912f6c82843ff35f6fd072f9329e821da1a897cdf44cc2f812d3ca999e8/data' :
        'community.wave.seqera.io/library/kofamscan:1.3.0--0a5b7fcd8f6e6678' }"

    output:
    path "kofamscan_db/", emit: db
    tuple val("${task.process}"), val('kofamscan'), eval("exec_annotation --version 2>&1 | sed 's/exec_annotation //'"), topic: versions, emit: versions_kofamscan

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    """
    mkdir -p kofamscan_db

    curl -fsSL ${args} https://www.genome.jp/ftp/db/kofam/ko_list.gz -o kofamscan_db/ko_list.gz
    gunzip -f kofamscan_db/ko_list.gz

    curl -fsSL ${args} https://www.genome.jp/ftp/db/kofam/profiles.tar.gz -o kofamscan_db/profiles.tar.gz
    tar -xzf kofamscan_db/profiles.tar.gz -C kofamscan_db
    rm -f kofamscan_db/profiles.tar.gz
    """

    stub:
    """
    mkdir -p kofamscan_db/profiles
    touch kofamscan_db/ko_list
    touch kofamscan_db/profiles/prokaryote.hal
    """
}
