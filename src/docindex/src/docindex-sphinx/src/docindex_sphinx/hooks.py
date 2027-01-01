"""
Sphinx event hooks for Meilisearch integration.

This module integrates with Sphinx's event system to automatically index
documentation as it's built.
"""

import logging
import os
import shlex
import shutil
import subprocess
from pathlib import Path

from docindex_core import DocumentIndexer, DocIndexConfig

logger = logging.getLogger(__name__)

_BROWSER_WASM_LOADER = """\
import * as bindings from "./oxirs_wasm_bg.js";

const wasmUrl = new URL("./oxirs_wasm_bg.wasm", import.meta.url);
const response = await fetch(wasmUrl);
if (!response.ok) {
    throw new Error("OxiRS WASM asset returned " + response.status);
}
const result = await WebAssembly.instantiate(await response.arrayBuffer(), {
    "./oxirs_wasm_bg.js": bindings
});
bindings.__wbg_set_wasm(result.instance.exports);
result.instance.exports.__wbindgen_start();

export {
    OxiRSStore, QueryResult, Triple, WasmSparqlStore, init, log, version
} from "./oxirs_wasm_bg.js";
"""


def setup_meilisearch_hooks(app):
    """Register Meilisearch/OxiRS event handlers with Sphinx.

    Add this to your Sphinx conf.py:

    from docindex_integration.hooks import setup_meilisearch_hooks

    def setup(app):
        setup_meilisearch_hooks(app)
    """

    app.add_config_value(
        "docindex_static_wasm_enabled", False, "html", types=frozenset({bool})
    )
    app.add_config_value(
        "docindex_rdf_hdt_enabled", True, "html", types=frozenset({bool})
    )

    # Initialize configuration
    if not hasattr(app.config, "docindex_backend"):
        app.config.docindex_backend = os.getenv("DOCINDEX_BACKEND", "oxirs").lower()

    if not hasattr(app.config, "meilisearch_enabled"):
        app.config.meilisearch_enabled = (
            os.getenv(
                "MEILISEARCH_ENABLED", os.getenv("DOCINDEX_ENABLED", "false")
            ).lower()
            == "true"
        )

    if not hasattr(app.config, "meilisearch_host"):
        app.config.meilisearch_host = os.getenv("MEILISEARCH_HOST", "localhost")

    if not hasattr(app.config, "meilisearch_port"):
        app.config.meilisearch_port = int(os.getenv("MEILISEARCH_PORT", "7700"))

    if not hasattr(app.config, "meilisearch_api_key"):
        app.config.meilisearch_api_key = os.getenv("MEILISEARCH_API_KEY")

    if not hasattr(app.config, "oxirs_url"):
        app.config.oxirs_url = os.getenv("OXIRS_URL")

    if not hasattr(app.config, "oxirs_storage_path"):
        app.config.oxirs_storage_path = os.getenv("OXIRS_STORAGE_PATH")

    # Register event handlers
    app.connect("config-inited", on_config_inited)
    app.connect("build-finished", on_build_finished)


def on_config_inited(app, config):
    """Event handler called when Sphinx config is initialized."""
    if not config.meilisearch_enabled:
        logger.debug("Indexing disabled")
        return

    logger.info(
        f"Indexing integration enabled (backend: {getattr(config, 'docindex_backend', 'milli')})"
    )


def on_build_finished(app, exception):
    """Event handler called when Sphinx build completes.

    Automatically indexes the HTML output if build was successful.
    """
    # Skip if disabled or build failed
    if exception:
        logger.warning(f"Build failed, skipping indexing: {exception}")
        return

    # Check if HTML build was performed
    if app.builder.name != "html":
        logger.debug(f"Skipping indexing for builder: {app.builder.name}")
        return

    static_wasm_enabled = getattr(app.config, "docindex_static_wasm_enabled", False)
    if not app.config.meilisearch_enabled and not static_wasm_enabled:
        return

    if app.config.meilisearch_enabled:
        logger.info(f"Indexing Sphinx HTML output to {app.config.docindex_backend}...")

    try:
        config = DocIndexConfig(
            backend=app.config.docindex_backend,
            host=app.config.meilisearch_host,
            port=app.config.meilisearch_port,
            api_key=app.config.meilisearch_api_key,
            url=app.config.oxirs_url,
            storage_path=app.config.oxirs_storage_path,
        )

        indexer = DocumentIndexer(config)

        html_dir = Path(app.outdir)
        if html_dir.exists() and (
            app.config.meilisearch_enabled
            or getattr(app.config, "docindex_static_wasm_enabled", False)
        ):
            exclude_patterns = getattr(
                app.config, "docindex_html_exclude_patterns", None
            )
            if exclude_patterns is None:
                stats = indexer.index_sphinx_html(html_dir)
            else:
                stats = indexer.index_sphinx_html(
                    html_dir, exclude_patterns=exclude_patterns
                )
            if app.config.meilisearch_enabled:
                logger.info(
                    f"✓ Indexed {stats.indexed_documents}/{stats.total_documents} documents "
                    f"({stats.success_rate:.1f}% success rate)"
                )
            if static_wasm_enabled:
                _write_static_wasm_assets(app, indexer.client)
        else:
            logger.error(f"HTML output directory not found: {html_dir}")

    except Exception as e:
        logger.error(f"Indexing failed: {e}")
        # Don't fail the build, just log the error


def _write_static_wasm_assets(app, backend) -> None:
    """Write the local OxiRS dataset and WASM runtime into the HTML output."""
    from docindex_core.backends.oxirs import OxiRSBackend

    if not isinstance(backend, OxiRSBackend):
        logger.warning("Static OxiRS WASM export requires the OxiRS backend")
        return

    static_dir = Path(app.outdir) / "_static"
    static_dir.mkdir(parents=True, exist_ok=True)
    ntriples_path = static_dir / "docindex.nt"
    ntriples_path.write_bytes(backend.dump_ntriples())
    if getattr(app.config, "docindex_rdf_hdt_enabled", True):
        _try_write_hdt(ntriples_path, static_dir / "docindex.hdt")

    package_dir = Path(app.srcdir).parent / "node_modules" / "@cooljapan" / "oxirs"
    for filename in ("oxirs_wasm_bg.js", "oxirs_wasm_bg.wasm"):
        source = package_dir / filename
        if not source.exists():
            raise FileNotFoundError(f"OxiRS WASM asset not found: {source}")
        shutil.copy2(source, static_dir / filename)
    (static_dir / "oxirs_wasm.js").write_text(
        _BROWSER_WASM_LOADER,
        encoding="utf-8",
    )


def _try_write_hdt(ntriples_path: Path, hdt_path: Path) -> bool:
    """Encode N-Triples as HDT when an encoder is available."""
    configured = os.getenv("DOCINDEX_HDT_COMMAND")
    commands = [shlex.split(configured)] if configured else []
    for executable in ("rdf2hdt", "hdt"):
        if shutil.which(executable):
            commands.append([executable])

    for command in commands:
        if not command:
            continue
        has_placeholders = any(
            "{input}" in part or "{output}" in part for part in command
        )
        argv = [
            part.format(input=str(ntriples_path), output=str(hdt_path))
            for part in command
        ]
        if not has_placeholders:
            argv.extend([str(ntriples_path), str(hdt_path)])
        try:
            subprocess.run(argv, check=True, capture_output=True, text=True)
        except (OSError, subprocess.CalledProcessError) as error:
            logger.warning("HDT export failed with %s: %s", command[0], error)
            continue
        if hdt_path.is_file() and hdt_path.stat().st_size:
            logger.info("Wrote static RDF-HDT dataset: %s", hdt_path)
            return True

    logger.info("No RDF-HDT encoder found; retaining static N-Triples dataset")
    return False


def setup(app):
    """Sphinx extension setup function.

    This allows the module to be used as a Sphinx extension in conf.py:

    extensions = [
        'docindex_integration.hooks'
    ]
    """
    setup_meilisearch_hooks(app)
    return {
        "version": "0.1.0",
        "parallel_read_safe": True,
        "parallel_write_safe": True,
    }
