#!/usr/bin/env python3
"""Build MultiQC custom-content TSV tables from Janus summary outputs."""

from __future__ import annotations

import argparse
from pathlib import Path


def build_protein_mqc(summary_files: list[Path], out_path: Path) -> None:
    rows: list[str] = []
    header: str | None = None
    for p in sorted(summary_files, key=lambda x: x.name):
        if not p.exists() or p.stat().st_size == 0:
            continue
        lines = [ln.rstrip("\n\r") for ln in p.read_text(encoding="utf-8", errors="replace").splitlines() if ln.strip()]
        if not lines:
            continue
        if header is None:
            header = lines[0]
        rows.extend(lines[1:])

    if header is None:
        return

    with out_path.open("w", encoding="utf-8") as out:
        out.write("# id: 'janus_protein_classification'\n")
        out.write("# section_name: 'Protein Classification Summary'\n")
        out.write("# description: 'Per-sample CDS counts annotated by Bakta and enabled protein classifiers.'\n")
        out.write("# plot_type: 'table'\n")
        out.write(f"{header}\n")
        for row in rows:
            out.write(f"{row}\n")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build MultiQC custom-content tables.")
    parser.add_argument("--protein-summaries", nargs="*", default=[])
    parser.add_argument("--out-protein-mqc", default="protein_classification_mqc.tsv")
    args = parser.parse_args()

    if args.protein_summaries:
        build_protein_mqc([Path(p) for p in args.protein_summaries], Path(args.out_protein_mqc))


if __name__ == "__main__":
    main()
