#!/usr/bin/env python3
"""List Markdown file addition dates and optionally update the docs TOC."""

import argparse
import re
import subprocess
import sys
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
TOC_ENTRY = re.compile(r"^\s*-\s+file:\s*(.*?)\s*$")
GIT_HEADER = re.compile(r"^(\S+)\t([0-9a-f]+)$")


@dataclass(frozen=True)
class AddedDoc:
    date: str
    commit: str
    path: str

    @property
    def toc_name(self) -> str:
        name = self.path.removeprefix("docs/").removesuffix(".md")
        return name

    def report_line(self, hide_commit: bool = False) -> str:
        if hide_commit:
            return f"{self.date} {self.path}"
        return f"{self.date} {self.commit} {self.path}"


def added_docs(repo_root: Path, hide_commit: bool = False) -> list[AddedDoc]:
    """Return added Markdown paths ordered like the displayed report."""
    result = subprocess.run(
        [
            "git",
            "log",
            "--diff-filter=A",
            "--format=%ad%x09%h",
            "--date=iso-strict",
            "--name-only",
            "--",
            "docs/*.md",
        ],
        cwd=repo_root,
        check=True,
        capture_output=True,
        text=True,
    )

    docs: list[AddedDoc] = []
    date = ""
    commit = ""
    for line in result.stdout.splitlines():
        if not line:
            continue
        header = GIT_HEADER.fullmatch(line)
        if header:
            date, commit = header.groups()
            if date.endswith("Z"):
                date = f"{date[:-1]}+00:00"
        elif not date:
            raise ValueError(f"Unexpected git log output: {line!r}")
        else:
            docs.append(AddedDoc(date=date, commit=commit, path=line))

    docs.sort(key=lambda doc: doc.report_line(hide_commit))
    return docs


def _toc_name(value: str) -> str:
    name = value.split(" #", 1)[0].strip().strip("'\"")
    return name.removeprefix("docs/").removesuffix(".md")


def _toc_entries(body: str) -> list[tuple[int, str]]:
    entries = []
    for line_number, line in enumerate(body.splitlines(), 1):
        match = TOC_ENTRY.match(line)
        if match:
            entries.append((line_number, _toc_name(match.group(1))))
    return entries


def overwrite_toc(toc_text: str, docs: list[AddedDoc]) -> str:
    """Globally order existing TOC pages by git history, flattening sections."""
    marker = "chapters:\n"
    if marker not in toc_text:
        raise ValueError("TOC is missing a `chapters:` section")
    prefix, body = toc_text.split(marker, 1)

    entries = _toc_entries(body)
    comments = []
    for line_number, line in enumerate(body.splitlines(), 1):
        stripped = line.strip()
        if not stripped or TOC_ENTRY.match(line) or stripped == "sections:":
            continue
        if stripped.startswith("#"):
            comments.append(stripped)
            continue
        raise ValueError(f"Unsupported TOC content at line {line_number}: {line}")

    rank = {}
    for doc in docs:
        rank.setdefault(doc.toc_name, len(rank))
    ordered = sorted(
        entries,
        key=lambda entry: (rank.get(entry[1], float("inf")), entry[0]),
    )

    lines = ["chapters:", *(f"- file: {name}" for _, name in ordered)]
    if comments:
        lines.extend(["", *comments])
    return prefix + "\n".join(lines) + "\n"


def reorder_papers_section(toc_text: str, docs: list[AddedDoc]) -> str:
    """Reorder only the direct file entries inside the top-level papers chapter."""
    lines = toc_text.splitlines(keepends=True)
    papers_start = next(
        (
            index
            for index, line in enumerate(lines)
            if re.fullmatch(r"-\s+file:\s*papers\s*", line.rstrip("\r\n"))
        ),
        None,
    )
    if papers_start is None:
        raise ValueError("TOC has no top-level `file: papers` chapter")

    papers_end = next(
        (
            index
            for index in range(papers_start + 1, len(lines))
            if re.match(r"^-\s+file:", lines[index])
        ),
        len(lines),
    )
    sections_index = next(
        (
            index
            for index in range(papers_start + 1, papers_end)
            if re.fullmatch(r"\s+sections:\s*", lines[index].rstrip("\r\n"))
        ),
        None,
    )
    if sections_index is None:
        raise ValueError("Top-level `file: papers` chapter has no `sections:`")

    entry_pattern = re.compile(r"^( *)-\s+file:\s*(.*?)\s*$")
    file_lines: list[tuple[int, str, str]] = []
    entry_indent: int | None = None
    for index in range(sections_index + 1, papers_end):
        match = entry_pattern.fullmatch(lines[index].rstrip("\r\n"))
        if not match:
            continue
        indent = len(match.group(1))
        if entry_indent is None:
            entry_indent = indent
        if indent == entry_indent:
            file_lines.append((index, _toc_name(match.group(2)), lines[index]))

    rank: dict[str, int] = {}
    for doc in docs:
        rank.setdefault(doc.toc_name, len(rank))
    sorted_lines = [
        original
        for _, _, original in sorted(
            file_lines,
            key=lambda entry: (rank.get(entry[1], float("inf")), entry[0]),
        )
    ]
    for (index, _, _), sorted_line in zip(file_lines, sorted_lines):
        lines[index] = sorted_line
    return "".join(lines)


def append_merge_toc(
    toc_text: str,
    docs: list[AddedDoc],
    input_fn: Callable[[str], str] | None = None,
) -> str:
    """Append report pages missing from the TOC, optionally asking per page."""
    existing = {name for _, name in _toc_entries(toc_text)}
    missing: list[str] = []
    seen = set(existing)
    for doc in docs:
        if doc.toc_name not in seen:
            missing.append(doc.toc_name)
            seen.add(doc.toc_name)

    additions: list[str] = []
    read_all: bool = False
    user_entered_quit: bool = False
    if input_fn is None:
        input_fn = input
    for name in missing:
        keep_looping = True
        while keep_looping:
            if not read_all:
                userinput = input_fn(f"Append {name!r}? [Y/n/a/q/quit] ").strip().lower()
            if read_all or userinput in ("", "y", "yes"):
                additions.append(name)
                keep_looping = False
            elif userinput in ("q", "quit"):
                keep_looping = False
                user_entered_quit = True
                break
            elif userinput in ("a", "all"):
                additions.append(name)
                read_all = True
            elif userinput in ("n", "no"):
                break
            else:
                print("ERROR: input not handled. Options: Y/n/a/q")
                # keep_looping = True
        if user_entered_quit:
            break

    if user_entered_quit:
        msg = "Quitting without writing any changes to disk in this function"
        print(msg)
        #return None
        raise NotImplementedError(msg)
    if not additions:
        return toc_text
    return toc_text.rstrip() + "\n" + "\n".join(
        f"- file: {name}" for name in additions
    ) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--hide-commit",
        action="store_true",
        help="omit the short commit hash from report rows",
    )
    parser.add_argument(
        "--toc-mode",
        choices=(
            "papers",
            "overwrite",
            "append-merge",
            "append-merge-interactively",
        ),
        default="papers",
        help=(
            "TOC update mode: papers reorders only the file: papers section "
            "(default); overwrite globally orders existing pages; "
            "append-merge adds missing report pages; "
            "append-merge-interactively asks before each addition"
        ),
    )
    args = parser.parse_args(argv)

    try:
        docs = added_docs(PROJECT_ROOT, hide_commit=args.hide_commit)
        toc_path = PROJECT_ROOT / "docs" / "_toc.yml"
        report_path = PROJECT_ROOT / "docs_md_by_date_added_to_git.txt"
        toc_text = toc_path.read_text(encoding="utf-8")
        if args.toc_mode == "papers":
            updated_toc = reorder_papers_section(toc_text, docs)
        elif args.toc_mode == "overwrite":
            updated_toc = overwrite_toc(toc_text, docs)
        else:
            input_fn = input if args.toc_mode == "append-merge-interactively" else (
                lambda _prompt: "y"
            )
            updated_toc = append_merge_toc(toc_text, docs, input_fn=input_fn)
        report = "".join(
            f"{doc.report_line(args.hide_commit)}\n" for doc in docs
        )
        report_path.write_text(report, encoding="utf-8")
        sys.stdout.write(report)
        if updated_toc != toc_text:
            toc_path.write_text(updated_toc, encoding="utf-8")
    except subprocess.CalledProcessError as error:
        if error.stderr:
            print(error.stderr.rstrip(), file=sys.stderr)
        return error.returncode or 1
    except (OSError, ValueError) as error:
        print(error, file=sys.stderr)
        return 1
    except EOFError:
        print("Interactive TOC merge ended before all choices were made.", file=sys.stderr)
        return 2

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
