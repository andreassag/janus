#!/usr/bin/env python3
"""Merge Bakta CDS annotations with optional protein classifier outputs."""

from __future__ import annotations

import argparse
import csv
import gzip
from collections import Counter, defaultdict
from pathlib import Path


def open_text(path: Path):
    if path.suffix == ".gz":
        return gzip.open(path, "rt", encoding="utf-8", errors="replace")
    return path.open("rt", encoding="utf-8", errors="replace")


def is_valid_file(path_str: str | None) -> Path | None:
    if not path_str:
        return None
    p = Path(path_str)
    if not p.exists() or p.stat().st_size == 0:
        return None
    return p


def parse_bakta_tsv(path: Path) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    header: list[str] | None = None
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line:
                continue
            if line.startswith("#Sequence Id"):
                header = line.lstrip("#").split("\t")
                continue
            if line.startswith("#"):
                continue
            parts = line.split("\t")
            if header is None:
                # Fallback to standard Bakta TSV columns
                header = [
                    "Sequence Id",
                    "Type",
                    "Start",
                    "Stop",
                    "Strand",
                    "Locus Tag",
                    "Gene",
                    "Product",
                    "DbXrefs",
                ]
            row = {header[i]: parts[i] if i < len(parts) else "" for i in range(len(header))}
            locus_tag = row.get("Locus Tag", "").strip()
            feat_type = row.get("Type", "").strip().lower()
            if not locus_tag or feat_type not in ("cds", "sorf"):
                continue
            rows.append(
                {
                    "locus_tag": locus_tag,
                    "sequence_id": row.get("Sequence Id", ""),
                    "type": row.get("Type", ""),
                    "start": row.get("Start", ""),
                    "stop": row.get("Stop", ""),
                    "strand": row.get("Strand", ""),
                    "gene": row.get("Gene", ""),
                    "product": row.get("Product", ""),
                    "dbxrefs": row.get("DbXrefs", ""),
                }
            )
    return rows


def parse_eggnog(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    header: list[str] | None = None
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("##"):
                continue
            if line.startswith("#query"):
                header = line.lstrip("#").split("\t")
                continue
            if line.startswith("#"):
                continue
            parts = line.split("\t")
            if header is None:
                continue
            row = {header[i]: parts[i] if i < len(parts) else "" for i in range(len(header))}
            q = row.get("query", "").strip()
            if not q:
                continue
            res[q] = {
                "eggnog_og": row.get("eggNOG_OGs", ""),
                "eggnog_cog_category": row.get("COG_category", ""),
                "eggnog_description": row.get("Description", ""),
                "eggnog_preferred_name": row.get("Preferred_name", ""),
                "eggnog_go": row.get("GOs", ""),
                "eggnog_ec": row.get("EC", ""),
                "eggnog_kegg_ko": row.get("KEGG_ko", ""),
                "eggnog_kegg_pathway": row.get("KEGG_Pathway", ""),
                "eggnog_pfams": row.get("PFAMs", ""),
            }
    return res


def parse_interproscan(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    acc_map: dict[str, set[str]] = defaultdict(set)
    desc_map: dict[str, set[str]] = defaultdict(set)
    sig_map: dict[str, set[str]] = defaultdict(set)
    go_map: dict[str, set[str]] = defaultdict(set)
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 5:
                continue
            q = parts[0].strip()
            if not q:
                continue
            sig_db = parts[3].strip() if len(parts) > 3 else ""
            sig_acc = parts[4].strip() if len(parts) > 4 else ""
            if sig_db and sig_acc:
                sig_map[q].add(f"{sig_db}:{sig_acc}")
            if len(parts) > 11 and parts[11].strip() and parts[11].strip() != "-":
                acc_map[q].add(parts[11].strip())
            if len(parts) > 12 and parts[12].strip() and parts[12].strip() != "-":
                desc_map[q].add(parts[12].strip())
            if len(parts) > 13 and parts[13].strip() and parts[13].strip() != "-":
                for go in parts[13].split("|"):
                    if go.strip():
                        go_map[q].add(go.strip())
    all_q = set(sig_map) | set(acc_map) | set(desc_map) | set(go_map)
    for q in all_q:
        res[q] = {
            "interpro_accessions": ";".join(sorted(acc_map[q])),
            "interpro_descriptions": ";".join(sorted(desc_map[q])),
            "interpro_signatures": ";".join(sorted(sig_map[q])),
            "interpro_go": ";".join(sorted(go_map[q])),
        }
    return res


def parse_kofamscan(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    best: dict[str, tuple[int, float, dict[str, str]]] = {}
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 6:
                continue
            sig = parts[0].strip()
            q = parts[1].strip()
            ko = parts[2].strip()
            score = parts[4].strip()
            evalue = parts[5].strip()
            defn = parts[6].strip() if len(parts) > 6 else ""
            if not q or not ko:
                continue
            is_sig = 0 if sig == "*" else 1
            try:
                ev = float(evalue)
            except ValueError:
                ev = 1e9
            prev = best.get(q)
            if prev is None or (is_sig, ev) < (prev[0], prev[1]):
                best[q] = (
                    is_sig,
                    ev,
                    {
                        "kofam_ko": ko,
                        "kofam_evalue": evalue,
                        "kofam_score": score,
                        "kofam_definition": defn,
                    },
                )
    for q, (_, _, data) in best.items():
        res[q] = data
    return res


def parse_hmmer(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    hits: dict[str, list[str]] = defaultdict(list)
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            parts = line.split(None, 18)
            if len(parts) < 6:
                continue
            target_name = parts[0]
            target_acc = parts[1]
            query_name = parts[2]
            evalue = parts[4]
            if query_name not in hits:
                hits[query_name] = []
            label = f"{target_name}({target_acc}):{evalue}" if target_acc != "-" else f"{target_name}:{evalue}"
            if len(hits[query_name]) < 3:
                hits[query_name].append(label)
    for q, hlist in hits.items():
        res[q] = {"hmmer_hits": ";".join(hlist)}
    return res


def parse_diamond(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 12:
                continue
            q = parts[0].strip()
            if not q or q in res:
                continue
            res[q] = {
                "diamond_top_hit": parts[1].strip(),
                "diamond_pident": parts[2].strip(),
                "diamond_evalue": parts[10].strip(),
                "diamond_bitscore": parts[11].strip(),
            }
    return res


def parse_psortb(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("SeqID"):
                continue
            parts = line.split("\t")
            if len(parts) < 3:
                continue
            q = parts[0].strip().split()[0]
            if not q:
                continue
            res[q] = {
                "psortb_localization": parts[1].strip(),
                "psortb_score": parts[2].strip(),
            }
    return res


def count_runs(seq: str, chars: set[str]) -> int:
    runs = 0
    in_run = False
    for ch in seq:
        if ch in chars:
            if not in_run:
                runs += 1
                in_run = True
        else:
            in_run = False
    return runs


def parse_tmbed(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    with open_text(path) as handle:
        lines = [ln.rstrip("\n\r") for ln in handle if ln.strip()]
    i = 0
    while i < len(lines):
        if lines[i].startswith(">"):
            q = lines[i][1:].strip().split()[0]
            topo = lines[i + 2].strip() if i + 2 < len(lines) else ""
            has_sp = "S" in topo
            tm_h = count_runs(topo, {"H", "h"})
            tm_b = count_runs(topo, {"B", "b"})
            if tm_b > 0:
                tclass = "TM_beta_barrel"
            elif tm_h > 0 and has_sp:
                tclass = "SP+TM_helix"
            elif tm_h > 0:
                tclass = "TM_helix"
            elif has_sp:
                tclass = "Signal_peptide"
            else:
                tclass = "Globular"
            res[q] = {
                "tmbed_topology_class": tclass,
                "tmbed_signal_peptide": "true" if has_sp else "false",
                "tmbed_tm_helices": str(tm_h),
                "tmbed_tm_beta_strands": str(tm_b),
            }
            i += 3
        else:
            i += 1
    return res


def parse_foldseek(path: Path | None) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 12:
                continue
            q = parts[0].strip()
            if not q or q in res:
                continue
            res[q] = {
                "foldseek_top_hit": parts[1].strip(),
                "foldseek_evalue": parts[10].strip(),
                "foldseek_bits": parts[11].strip(),
                "foldseek_prob": parts[14].strip() if len(parts) > 14 else "",
            }
    return res


def parse_mmseqs(path: Path | None, sample_id: str) -> dict[str, dict[str, str]]:
    res: dict[str, dict[str, str]] = {}
    if not path:
        return res
    rep_counts: Counter[str] = Counter()
    member_to_rep: dict[str, str] = {}
    prefix = f"{sample_id}__"
    with open_text(path) as handle:
        for line in handle:
            line = line.rstrip("\n\r")
            if not line:
                continue
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            rep, member = parts[0].strip(), parts[1].strip()
            rep_counts[rep] += 1
            if member.startswith(prefix):
                locus = member[len(prefix) :]
                member_to_rep[locus] = rep
    for locus, rep in member_to_rep.items():
        res[locus] = {
            "mmseqs_cluster_rep": rep,
            "mmseqs_cluster_size": str(rep_counts[rep]),
        }
    return res


def main() -> None:
    parser = argparse.ArgumentParser(description="Merge Bakta TSV with protein classifier outputs.")
    parser.add_argument("--sample-id", required=True)
    parser.add_argument("--bakta-tsv", required=True)
    parser.add_argument("--eggnog")
    parser.add_argument("--interproscan")
    parser.add_argument("--kofamscan")
    parser.add_argument("--hmmer")
    parser.add_argument("--diamond")
    parser.add_argument("--psortb")
    parser.add_argument("--tmbed")
    parser.add_argument("--foldseek")
    parser.add_argument("--mmseqs")
    parser.add_argument("--out-tsv", required=True)
    parser.add_argument("--out-summary", required=True)
    args = parser.parse_args()

    bakta_rows = parse_bakta_tsv(Path(args.bakta_tsv))
    eggnog = parse_eggnog(is_valid_file(args.eggnog))
    interpro = parse_interproscan(is_valid_file(args.interproscan))
    kofam = parse_kofamscan(is_valid_file(args.kofamscan))
    hmmer = parse_hmmer(is_valid_file(args.hmmer))
    diamond = parse_diamond(is_valid_file(args.diamond))
    psortb = parse_psortb(is_valid_file(args.psortb))
    tmbed = parse_tmbed(is_valid_file(args.tmbed))
    foldseek = parse_foldseek(is_valid_file(args.foldseek))
    mmseqs = parse_mmseqs(is_valid_file(args.mmseqs), args.sample_id)

    columns = [
        "locus_tag",
        "sequence_id",
        "type",
        "start",
        "stop",
        "strand",
        "gene",
        "product",
        "dbxrefs",
        "eggnog_og",
        "eggnog_cog_category",
        "eggnog_description",
        "eggnog_preferred_name",
        "eggnog_go",
        "eggnog_ec",
        "eggnog_kegg_ko",
        "eggnog_kegg_pathway",
        "eggnog_pfams",
        "interpro_accessions",
        "interpro_descriptions",
        "interpro_signatures",
        "interpro_go",
        "kofam_ko",
        "kofam_evalue",
        "kofam_score",
        "kofam_definition",
        "hmmer_hits",
        "diamond_top_hit",
        "diamond_pident",
        "diamond_evalue",
        "diamond_bitscore",
        "psortb_localization",
        "psortb_score",
        "tmbed_topology_class",
        "tmbed_signal_peptide",
        "tmbed_tm_helices",
        "tmbed_tm_beta_strands",
        "foldseek_top_hit",
        "foldseek_evalue",
        "foldseek_bits",
        "foldseek_prob",
        "mmseqs_cluster_rep",
        "mmseqs_cluster_size",
    ]

    counts = Counter()
    with open(args.out_tsv, "w", newline="", encoding="utf-8") as out_f:
        writer = csv.DictWriter(out_f, fieldnames=columns, delimiter="\t", extrasaction="ignore")
        writer.writeheader()
        for row in bakta_rows:
            lt = row["locus_tag"]
            counts["total_cds"] += 1
            if row["product"] and "hypothetical protein" not in row["product"].lower():
                counts["bakta_annotated"] += 1
            for source_name, mapping in [
                ("eggnog_annotated", eggnog),
                ("interpro_annotated", interpro),
                ("kofam_annotated", kofam),
                ("hmmer_annotated", hmmer),
                ("diamond_annotated", diamond),
                ("psortb_annotated", psortb),
                ("tmbed_annotated", tmbed),
                ("foldseek_annotated", foldseek),
                ("mmseqs_clustered", mmseqs),
            ]:
                if lt in mapping:
                    row.update(mapping[lt])
                    counts[source_name] += 1
            writer.writerow({col: row.get(col, "") for col in columns})

    summary_cols = [
        "sample",
        "total_cds",
        "bakta_annotated",
        "eggnog_annotated",
        "interpro_annotated",
        "kofam_annotated",
        "hmmer_annotated",
        "diamond_annotated",
        "psortb_annotated",
        "tmbed_annotated",
        "foldseek_annotated",
        "mmseqs_clustered",
    ]
    with open(args.out_summary, "w", newline="", encoding="utf-8") as sum_f:
        writer = csv.DictWriter(sum_f, fieldnames=summary_cols, delimiter="\t")
        writer.writeheader()
        summary_row = {"sample": args.sample_id}
        for col in summary_cols[1:]:
            summary_row[col] = str(counts[col])
        writer.writerow(summary_row)


if __name__ == "__main__":
    main()
