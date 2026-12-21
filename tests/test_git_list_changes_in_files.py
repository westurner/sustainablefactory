import os
import subprocess
from pathlib import Path

from tools import git_list_changes_in_files as git_list


def _git(repo: Path, *args: str, env: dict[str, str] | None = None) -> str:
    result = subprocess.run(
        ["git", *args],
        cwd=repo,
        check=True,
        capture_output=True,
        text=True,
        env=env,
    )
    return result.stdout.strip()


def _commit_file(repo: Path, relative_path: str, date: str) -> str:
    path = repo / relative_path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("test\n", encoding="utf-8")
    _git(repo, "add", relative_path)
    env = os.environ.copy()
    env.update({"GIT_AUTHOR_DATE": date, "GIT_COMMITTER_DATE": date})
    _git(repo, "commit", "-m", f"Add {relative_path}", env=env)
    return _git(repo, "rev-parse", "--short", "HEAD")


def _init_repo(path: Path) -> None:
    path.mkdir()
    _git(path, "init", "-q")
    _git(path, "config", "user.name", "Test")
    _git(path, "config", "user.email", "test@example.invalid")


def test_added_docs_are_sorted_and_report_can_hide_commit(tmp_path):
    repo = tmp_path / "repo"
    _init_repo(repo)
    first_commit = _commit_file(
        repo, "docs/first.md", "2024-01-01T00:00:00+00:00"
    )
    second_commit = _commit_file(
        repo, "docs/second.md", "2024-01-02T00:00:00+00:00"
    )

    docs = git_list.added_docs(repo)

    assert [doc.report_line() for doc in docs] == [
        f"2024-01-01T00:00:00+00:00 {first_commit} docs/first.md",
        f"2024-01-02T00:00:00+00:00 {second_commit} docs/second.md",
    ]
    assert docs[0].report_line(hide_commit=True) == (
        "2024-01-01T00:00:00+00:00 docs/first.md"
    )


def test_overwrite_toc_sorts_existing_pages_and_keeps_unranked_entries():
    toc = (
        "format: jb-book\n"
        "chapters:\n"
        "- file: stale\n"
        "- file: second\n"
        "  sections:\n"
        "  - file: first\n"
        "#- file: placeholder\n"
    )
    docs = [
        git_list.AddedDoc("2024-01-01", "aaa111", "docs/first.md"),
        git_list.AddedDoc("2024-01-02", "bbb222", "docs/second.md"),
    ]

    updated = git_list.overwrite_toc(toc, docs)

    assert updated == (
        "format: jb-book\n"
        "chapters:\n"
        "- file: first\n"
        "- file: second\n"
        "- file: stale\n"
        "\n"
        "#- file: placeholder\n"
    )


def test_reorder_papers_section_preserves_other_chapters_and_group():
    toc = (
        "format: jb-book\n"
        "chapters:\n"
        "- file: readme\n"
        "- file: papers\n"
        "  sections:\n"
        "  - file: second\n"
        "  - file: stale\n"
        "  - file: first\n"
        "- file: references\n"
    )
    docs = [
        git_list.AddedDoc("2024-01-01", "aaa111", "docs/first.md"),
        git_list.AddedDoc("2024-01-02", "bbb222", "docs/second.md"),
    ]

    updated = git_list.reorder_papers_section(toc, docs)

    assert updated == (
        "format: jb-book\n"
        "chapters:\n"
        "- file: readme\n"
        "- file: papers\n"
        "  sections:\n"
        "  - file: first\n"
        "  - file: second\n"
        "  - file: stale\n"
        "- file: references\n"
    )


def test_append_merge_adds_missing_pages_without_reordering_existing():
    toc = "format: jb-book\nchapters:\n- file: existing\n"
    docs = [
        git_list.AddedDoc("2024-01-01", "aaa111", "docs/existing.md"),
        git_list.AddedDoc("2024-01-02", "bbb222", "docs/new.md"),
    ]

    updated = git_list.append_merge_toc(toc, docs, input_fn=lambda _prompt: "y")

    assert updated == toc + "- file: new\n"


def test_interactive_append_merge_uses_user_choices():
    toc = "chapters:\n"
    docs = [
        git_list.AddedDoc("2024-01-01", "aaa111", "docs/skip.md"),
        git_list.AddedDoc("2024-01-02", "bbb222", "docs/keep.md"),
    ]
    choices = iter(("n", "y"))

    updated = git_list.append_merge_toc(
        toc, docs, input_fn=lambda _prompt: next(choices)
    )

    assert updated == "chapters:\n- file: keep\n"


def test_main_writes_report_and_overwrites_toc(monkeypatch, tmp_path, capsys):
    repo = tmp_path / "repo"
    _init_repo(repo)
    _commit_file(repo, "docs/page.md", "2024-01-01T00:00:00+00:00")
    docs_dir = repo / "docs"
    (docs_dir / "_toc.yml").write_text(
        "format: jb-book\n"
        "chapters:\n"
        "- file: readme\n"
        "- file: papers\n"
        "  sections:\n"
        "  - file: page\n"
        "  - file: stale\n"
        "- file: references\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(git_list, "PROJECT_ROOT", repo)

    assert git_list.main(["--hide-commit"]) == 0

    expected_report = "2024-01-01T00:00:00+00:00 docs/page.md\n"
    assert capsys.readouterr().out == expected_report
    assert (repo / "docs_md_by_date_added_to_git.txt").read_text(
        encoding="utf-8"
    ) == expected_report
    assert (docs_dir / "_toc.yml").read_text(encoding="utf-8") == (
        "format: jb-book\n"
        "chapters:\n"
        "- file: readme\n"
        "- file: papers\n"
        "  sections:\n"
        "  - file: page\n"
        "  - file: stale\n"
        "- file: references\n"
    )


def test_added_docs_normalizes_utc_z_suffix(monkeypatch, tmp_path):
    def fake_run(*_args, **_kwargs):
        return subprocess.CompletedProcess(
            args=["git", "log"],
            returncode=0,
            stdout="2024-01-01T00:00:00Z\ta00fccd\ndocs/first.md\n",
            stderr="",
        )

    monkeypatch.setattr(git_list.subprocess, "run", fake_run)

    docs = git_list.added_docs(tmp_path)

    assert [doc.report_line() for doc in docs] == [
        "2024-01-01T00:00:00+00:00 a00fccd docs/first.md"
    ]
    assert docs[0].report_line(hide_commit=True) == (
        "2024-01-01T00:00:00+00:00 docs/first.md"
    )
