process MMSEQS_PROTEINCLUSTER {
    tag "cohort"
    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/mmseqs2:18.8cc5c--hd6d6fdc_0' :
        'quay.io/biocontainers/mmseqs2:18.8cc5c--hd6d6fdc_0' }"

    input:
    val sample_ids
    path fastas, stageAs: 'input_fastas/*'

    output:
    path "protein_clusters_rep_seq.fasta", emit: rep_fasta
    path "protein_clusters_cluster.tsv"  , emit: cluster_tsv
    tuple val("${task.process}"), val('mmseqs2'), eval("mmseqs version"), topic: versions, emit: versions_mmseqs2

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def ids_str = sample_ids.join(' ')
    def fasta_names = fastas instanceof List ? fastas.collect { f -> f.name } : [fastas.name]
    def files_str = fasta_names.collect { n -> "input_fastas/${n}" }.join(' ')
    """
    python3 - <<'PY'
    sample_ids = "${ids_str}".split()
    fasta_files = "${files_str}".split()
    with open("pooled_proteins.faa", "w") as out:
        for sid, fpath in zip(sample_ids, fasta_files):
            with open(fpath) as inp:
                for line in inp:
                    if line.startswith(">"):
                        header = line[1:].strip().split()[0]
                        out.write(f">{sid}__{header}\\n")
                    else:
                        out.write(line)
    PY

    mkdir -p tmp
    mmseqs easy-linclust \\
        pooled_proteins.faa \\
        protein_clusters \\
        tmp \\
        --threads ${task.cpus} \\
        ${args}
    rm -rf tmp pooled_proteins.faa
    """

    stub:
    """
    touch protein_clusters_rep_seq.fasta
    touch protein_clusters_cluster.tsv
    """
}
