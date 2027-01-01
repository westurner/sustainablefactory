import json

from fastapi.testclient import TestClient
import pytest

from docindex_core.backends.oxirs import OxiRSBackend, OxiRSConfig, RDF_TYPE
from docindex_core.config import DocIndexConfig, DocumentType, SearchResult
from docindex_core.streaming import create_app


def result(identifier: str, title: str) -> SearchResult:
    return SearchResult(
        id=identifier,
        type=DocumentType.SPHINX_HTML,
        title=title,
        url=f"/{identifier}.html",
        content_snippet=f"Snippet for {title}",
        relevance_score=1.0,
    )


class StreamingBackend:
    def __init__(self):
        self.calls = []

    def stream_search(self, index_name, query, limit=20, offset=0):
        self.calls.append((index_name, query, limit, offset))
        yield result("first", "First result")
        yield result("second", "Second result")


def test_search_stream_emits_one_json_object_per_result_and_allows_cors():
    backend = StreamingBackend()
    app = create_app(
        backend=backend,
        allow_origins=["http://docs.example"],
    )

    with TestClient(app) as client:
        response = client.get(
            "/search/stream",
            params={"q": "  carbon  ", "index": "all", "limit": 2, "offset": 1},
            headers={"Origin": "http://docs.example"},
        )

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("application/x-ndjson")
    assert response.headers["access-control-allow-origin"] == "http://docs.example"
    assert backend.calls == [("all", "carbon", 2, 1)]
    streamed = [json.loads(line) for line in response.text.splitlines()]
    assert [item["id"] for item in streamed] == ["first", "second"]
    assert streamed[0]["type"] == "sphinx_html"


def test_search_stream_reports_late_backend_errors_as_ndjson(caplog):
    class BrokenBackend:
        def stream_search(self, *args, **kwargs):
            yield result("first", "First result")
            raise RuntimeError("internal connection detail")

    with TestClient(create_app(backend=BrokenBackend())) as client:
        response = client.get("/search/stream", params={"q": "carbon"})

    lines = [json.loads(line) for line in response.text.splitlines()]
    assert lines[0]["id"] == "first"
    assert lines[1] == {
        "error": "Search backend failed while streaming results."
    }
    assert "internal connection detail" in caplog.text


def test_search_stream_validates_query_and_index_before_search():
    backend = StreamingBackend()
    with TestClient(create_app(backend=backend)) as client:
        blank_query = client.get("/search/stream", params={"q": "   "})
        invalid_index = client.get(
            "/search/stream",
            params={"q": "carbon", "index": "all> GRAPH <"},
        )

    assert blank_query.status_code == 422
    assert invalid_index.status_code == 422
    assert backend.calls == []


def test_search_stream_creates_a_backend_from_config_without_index_mutations():
    app = create_app(config=DocIndexConfig(backend="oxirs"))

    assert app.state.search_backend.__class__.__name__ == "OxiRSBackend"


def test_search_stream_loads_a_static_ntriples_index(tmp_path):
    namespace = "http://westurner.github.io/sustainablefactory/docindex/#"
    subject = "http://example.test/doc/sustainable"
    ntriples = tmp_path / "docindex.nt"
    ntriples.write_text(
        "\n".join(
            [
                f"<{subject}> <{RDF_TYPE}> <{namespace}Document> .",
                f'<{subject}> <{namespace}id> "fixture-1" .',
                f'<{subject}> <{namespace}type> "sphinx_html" .',
                f'<{subject}> <{namespace}title> "Sustainable fixture" .',
                f'<{subject}> <{namespace}content> "A sustainable example." .',
                f'<{subject}> <{namespace}filename> "fixture.html" .',
            ]
        )
        + "\n",
        encoding="utf-8",
    )
    backend = OxiRSBackend(OxiRSConfig())

    with TestClient(create_app(backend=backend, static_ntriples_path=ntriples)) as client:
        response = client.get("/search/stream", params={"q": "sustainable"})

    assert response.status_code == 200
    streamed = [json.loads(line) for line in response.text.splitlines()]
    assert [item["id"] for item in streamed] == ["fixture-1"]
    assert streamed[0]["title"] == "Sustainable fixture"


def test_search_stream_rejects_static_data_for_non_oxirs_backend():
    class Backend:
        def stream_search(self, *args, **kwargs):
            return iter(())

    with pytest.raises(ValueError, match="requires a local OxiRS backend"):
        create_app(backend=Backend(), static_ntriples_path="docindex.nt")
