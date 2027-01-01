"""Optional HTTP endpoint that streams DocIndex results as NDJSON."""

from __future__ import annotations

import argparse
import json
import logging
import os
import re
from collections.abc import Sequence
from pathlib import Path

from .backends.base import BaseSearchBackend
from .config import DocIndexConfig
from .indexer import create_search_backend

logger = logging.getLogger(__name__)
_INDEX_NAME = re.compile(r"[A-Za-z0-9._-]{1,128}\Z")


def create_app(
    backend: BaseSearchBackend | None = None,
    config: DocIndexConfig | None = None,
    allow_origins: Sequence[str] | None = None,
    static_ntriples_path: str | Path | None = None,
):
    """Create the optional FastAPI app that streams one JSON result per line."""
    try:
        from fastapi import FastAPI, HTTPException, Query
        from fastapi.middleware.cors import CORSMiddleware
        from fastapi.responses import StreamingResponse
    except ImportError as error:
        raise RuntimeError(
            "Install docindex-core with the 'streaming' extra to serve NDJSON search."
        ) from error

    active_backend = (
        backend if backend is not None else create_search_backend(config)
    )
    static_path = static_ntriples_path or os.environ.get(
        "DOCINDEX_STREAM_NTRIPLES"
    )
    if static_path:
        from .backends.oxirs import OxiRSBackend

        if not isinstance(active_backend, OxiRSBackend):
            raise ValueError(
                "DOCINDEX_STREAM_NTRIPLES requires a local OxiRS backend."
            )
        active_backend.load_ntriples(static_path)

    if allow_origins is None:
        origins = [
            origin.strip()
            for origin in os.environ.get(
                "DOCINDEX_STREAM_ALLOWED_ORIGINS", ""
            ).split(",")
            if origin.strip()
        ]
    else:
        origins = list(allow_origins)

    app = FastAPI(title="DocIndex streaming search")
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        allow_methods=["GET"],
        allow_headers=["Accept"],
    )
    app.state.search_backend = active_backend

    @app.get("/search/stream")
    def search_stream(
        q: str = Query(..., min_length=1, max_length=1024),
        index: str = Query("all", min_length=1, max_length=128),
        limit: int = Query(20, ge=1, le=100),
        offset: int = Query(0, ge=0),
    ):
        query = q.strip()
        if not query:
            raise HTTPException(status_code=422, detail="query must not be blank")
        if not _INDEX_NAME.fullmatch(index):
            raise HTTPException(status_code=422, detail="invalid index name")

        def encode_results():
            try:
                for result in active_backend.stream_search(
                    index,
                    query,
                    limit=limit,
                    offset=offset,
                ):
                    encoded_result = json.dumps(
                        result.model_dump(mode="json"),
                        separators=(",", ":"),
                    )
                    yield encoded_result + "\n"
            except Exception:
                logger.exception("DocIndex search failed while streaming results")
                yield json.dumps(
                    {"error": "Search backend failed while streaming results."}
                ) + "\n"

        return StreamingResponse(
            encode_results(),
            media_type="application/x-ndjson",
            headers={
                "Cache-Control": "no-cache",
                "X-Accel-Buffering": "no",
            },
        )

    return app


def main() -> None:
    """Run the local NDJSON search service."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--host",
        default=os.environ.get("DOCINDEX_STREAM_HOST", "127.0.0.1"),
        help="interface to bind (default: localhost only)",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=int(os.environ.get("DOCINDEX_STREAM_PORT", "7879")),
        help="HTTP port",
    )
    args = parser.parse_args()

    try:
        import uvicorn
    except ImportError as error:
        raise RuntimeError(
            "Install docindex-core with the 'streaming' extra to run the service."
        ) from error

    uvicorn.run(create_app(), host=args.host, port=args.port)
