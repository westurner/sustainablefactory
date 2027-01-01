from types import SimpleNamespace

import pytest

from docindex_core.config import IndexingStats


@pytest.fixture
def stats_obj():
    return IndexingStats(
        total_documents=2,
        indexed_documents=2,
        skipped_documents=0,
        errors=0,
        start_time="2026-01-01T00:00:00",
        end_time="2026-01-01T00:00:01",
        duration_seconds=1.0,
    )


def test_hooks_setup_and_build_finished(monkeypatch, tmp_path, stats_obj):
    import docindex_sphinx.hooks as hooks

    calls = []

    class FakeIndexer:
        def __init__(self, cfg):
            calls.append(("init", cfg.host))

        def index_sphinx_html(self, outdir):
            calls.append(("index", str(outdir)))
            return stats_obj

    monkeypatch.setattr(hooks, "DocumentIndexer", FakeIndexer)

    class App:
        def __init__(self):
            self.config = SimpleNamespace()
            self.builder = SimpleNamespace(name="html")
            self.outdir = str(tmp_path)
            self._events = []

        def connect(self, event, func):
            self._events.append((event, func.__name__))

        def add_config_value(self, name, default, rebuild, **kwargs):
            setattr(self.config, name, default)

    app = App()
    hooks.setup_meilisearch_hooks(app)
    assert any(ev[0] == "build-finished" for ev in app._events)

    cfg_disabled = SimpleNamespace(meilisearch_enabled=False)
    hooks.on_config_inited(app, cfg_disabled)
    cfg_enabled = SimpleNamespace(
        meilisearch_enabled=True,
        meilisearch_host="localhost",
        meilisearch_port=7700,
    )
    hooks.on_config_inited(app, cfg_enabled)

    app.config.meilisearch_enabled = False
    hooks.on_build_finished(app, None)

    app.config.meilisearch_enabled = True
    hooks.on_build_finished(app, RuntimeError("build failed"))

    app.builder.name = "dirhtml"
    hooks.on_build_finished(app, None)

    app.builder.name = "html"
    app.outdir = str(tmp_path / "missing")
    hooks.on_build_finished(app, None)

    app.outdir = str(tmp_path)
    hooks.on_build_finished(app, None)
    assert any(c[0] == "index" for c in calls)

    class RaisingIndexer:
        def __init__(self, cfg):
            raise RuntimeError("init failed")

    monkeypatch.setattr(hooks, "DocumentIndexer", RaisingIndexer)
    hooks.on_build_finished(app, None)

    meta = hooks.setup(app)
    assert meta["parallel_read_safe"] is True


def test_hooks_importerror_fallback_module():
    import importlib

    m = importlib.import_module("docindex_sphinx.hooks")
    assert hasattr(m, "setup")


def test_hdt_export_uses_configured_encoder(monkeypatch, tmp_path):
    import docindex_sphinx.hooks as hooks

    source = tmp_path / "docindex.nt"
    target = tmp_path / "docindex.hdt"
    source.write_text("<urn:s> <urn:p> <urn:o> .\n", encoding="utf-8")

    monkeypatch.setenv("DOCINDEX_HDT_COMMAND", "fake-rdf2hdt {input} {output}")
    monkeypatch.setattr(hooks.shutil, "which", lambda name: None)

    def fake_run(argv, **kwargs):
        target.write_bytes(source.read_bytes())

    monkeypatch.setattr(hooks.subprocess, "run", fake_run)

    assert hooks._try_write_hdt(source, target) is True
    assert target.read_bytes() == source.read_bytes()


def test_static_wasm_assets_use_a_browser_native_loader(tmp_path):
    from pathlib import Path

    import docindex_sphinx.hooks as hooks
    from docindex_core.backends.oxirs import OxiRSBackend, OxiRSConfig

    source_dir = tmp_path / "docs"
    package_dir = tmp_path / "node_modules" / "@cooljapan" / "oxirs"
    package_dir.mkdir(parents=True)
    source_dir.mkdir()
    (package_dir / "oxirs_wasm.js").write_text(
        'import * as wasm from "./oxirs_wasm_bg.wasm";\n',
        encoding="utf-8",
    )
    (package_dir / "oxirs_wasm_bg.js").write_text(
        "export function __wbg_set_wasm(value) {}\n",
        encoding="utf-8",
    )
    (package_dir / "oxirs_wasm_bg.wasm").write_bytes(b"wasm-binary")

    app = SimpleNamespace(
        srcdir=str(source_dir),
        outdir=str(tmp_path / "build"),
        config=SimpleNamespace(docindex_rdf_hdt_enabled=False),
    )
    backend = OxiRSBackend(OxiRSConfig())

    hooks._write_static_wasm_assets(app, backend)

    static_dir = Path(app.outdir) / "_static"
    loader = (static_dir / "oxirs_wasm.js").read_text(encoding="utf-8")
    assert 'new URL("./oxirs_wasm_bg.wasm", import.meta.url)' in loader
    assert 'WebAssembly.instantiate(await response.arrayBuffer()' in loader
    assert 'import * as wasm from "./oxirs_wasm_bg.wasm"' not in loader
    assert (static_dir / "oxirs_wasm_bg.js").read_text(encoding="utf-8") == (
        "export function __wbg_set_wasm(value) {}\n"
    )
    assert (static_dir / "oxirs_wasm_bg.wasm").read_bytes() == b"wasm-binary"
