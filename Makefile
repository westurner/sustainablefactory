
# sustainablefactory Makefile
# Build automation for documentation, data processing, and testing

# Optional explicit virtualenv path, e.g. `make ... VENV=.venv`.
VENV ?=
PYTHON ?= $(if $(VENV),$(VENV)/bin/python,$(if $(wildcard .venv/bin/python),.venv/bin/python,$(if $(wildcard $(HOME)/.venv/bin/python),$(HOME)/.venv/bin/python,python3)))

# Installer selector: auto|uv|pip. auto prefers uv with pip fallback.
INSTALLER ?= auto

# Container
PODMAN ?= $(if $(shell command -v flatpak-spawn 2>/dev/null),flatpak-spawn podman,$(if $(shell command -v podman 2>/dev/null),podman,$(if $(shell command -v podman-remote 2>/dev/null),podman-remote,podman)))
CONTAINER_USER ?= appuser
CONTAINER_WORKSPACE ?= /workspaces/$(notdir $(CURDIR))
PODMAN_SOCKET ?= $(XDG_RUNTIME_DIR)/podman/podman.sock

# Signals Lean4 library
SIGNALS_LAKE_VOLUME ?= sustainablefactory-$(notdir $(CURDIR))-signals-lake
SIGNALS_ELAN_TOOLCHAINS_VOLUME ?= sustainablefactory-$(notdir $(CURDIR))-elan-toolchains
SIGNALS_CONTAINER_RUNTIME ?= podman
SIGNALS_E2E_IMAGE ?= sustainablefactory-e2e-lean

# docindex Meilisearch
MEILISEARCH_HOST ?= localhost
MEILISEARCH_URL ?= http://$(MEILISEARCH_HOST):7700
MEILI_MASTER_KEY ?= dev-key


.PHONY: default
default: help

.PHONY: help
help:
	@echo "help  #  Display available tasks and their descriptions"
	@grep -E '^\s+@echo "[^:]+  #  ' Makefile | sed 's/^\s*@echo "//' | sed 's/"$$//'

.PHONY: docs
docs: docs_local

.PHONY: docs_local
docs_local:
	@echo "docs_local  #  Build the sustainablefactory Sphinx documentation locally"
	rm -f -- docs/tables_and_figures* "docs/_static/docindex.nt"
	$(MAKE) -C docs html

.PHONY: docs_deploy
docs_deploy:
	@echo "docs_deploy  #  Publish locally built documentation to GitHub Pages (gh-pages)"
	@set -eu; \
		git remote get-url origin >/dev/null; \
		worktree=.tmp/gh-pages; \
		if [ -e "$$worktree" ]; then \
			echo "Refusing to overwrite existing path: $$worktree" >&2; \
			exit 1; \
		fi; \
		if [ ! -d .tmp ]; then mkdir -p .tmp && chmod 1777 .tmp; fi; \
		git fetch origin; \
		if git show-ref --verify --quiet refs/remotes/origin/gh-pages; then \
			git worktree add --detach "$$worktree" refs/remotes/origin/gh-pages; \
		elif git show-ref --verify --quiet refs/heads/gh-pages; then \
			git worktree add "$$worktree" gh-pages; \
		else \
			git worktree add --orphan -b gh-pages "$$worktree"; \
		fi; \
		cleanup() { git worktree remove --force "$$worktree" >/dev/null 2>&1 || true; }; \
		trap cleanup EXIT; \
		find "$$worktree" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf -- {} +; \
		cp -R docs/_build/html/. "$$worktree"/; \
		rm -f -- "$$worktree"/tables_and_figures.html "$$worktree"/.doctrees/tables_and_figures.doctree "$$worktree"/_static/docindex.nt; \
		touch "$$worktree"/.nojekyll; \
		git -C "$$worktree" add --all; \
		if git -C "$$worktree" diff --cached --quiet; then \
			echo "GitHub Pages is already up to date"; \
		else \
			git -C "$$worktree" commit -m "DOC: build documentation"; \
			git -C "$$worktree" push origin HEAD:gh-pages; \
		fi

.PHONY: signals_build
signals_build:
	@echo "signals_build  #  Build the sustainablefactory/src/signals library"
	$(MAKE) -C src/signals lean-cache lean-build

.PHONY: signals_blueprint
signals_blueprint:
	@echo "signals_blueprint  #  Build the Signals HTML blueprint and API reference"
	$(MAKE) -C src/signals blueprint

.PHONY: signals_blueprint_profile
signals_blueprint_profile:
	@echo "signals_blueprint_profile  #  Profile the Signals blueprint build phases"
	$(MAKE) -C src/signals blueprint-profile

.PHONY: signals_build_e2e
signals_build_e2e:
	@echo "signals_build_e2e  #  Build Signals inside the E2E container using the devcontainer volumes"
	@test -S "$(PODMAN_SOCKET)" || echo "Note: Podman socket not found at $(PODMAN_SOCKET); building Signals without Docker socket mount"
	@$(SIGNALS_CONTAINER_RUNTIME) image exists "$(SIGNALS_E2E_IMAGE)" || $(MAKE) signals_e2e_image
	$(SIGNALS_CONTAINER_RUNTIME) run --rm \
		--security-opt=label=disable \
		--user="$(CONTAINER_USER)" \
		--userns=keep-id \
		-v "$(CURDIR):$(CONTAINER_WORKSPACE)" \
		-v "$(SIGNALS_LAKE_VOLUME):$(CONTAINER_WORKSPACE)/src/signals/.lake" \
		-v "$(SIGNALS_ELAN_TOOLCHAINS_VOLUME):/home/$(CONTAINER_USER)/.elan/toolchains" \
		$(if $(shell test -S "$(PODMAN_SOCKET)" && echo 1),-v "$(PODMAN_SOCKET):$(PODMAN_SOCKET)" -e DOCKER_HOST="unix://$(PODMAN_SOCKET)",) \
		-w "$(CONTAINER_WORKSPACE)" \
		"$(SIGNALS_E2E_IMAGE)" \
		sh -lc 'sudo chown $(CONTAINER_USER):$(CONTAINER_USER) src/signals/.lake /home/$(CONTAINER_USER)/.elan/toolchains && make signals_build'

.PHONY: signals_e2e_image signals_build_e2e_build_image
signals_e2e_image: signals_build_e2e_build_image

.PHONY: signals_build_e2e_build_image
signals_build_e2e_build_image:
	@echo "signals_e2e_image  #  Build the Lean-capable E2E image"
	$(SIGNALS_CONTAINER_RUNTIME) build --security-opt=label=disable -f Dockerfile.e2e -t "$(SIGNALS_E2E_IMAGE)" .

.PHONY: generate_acronyms
generate_acronyms:
	@echo "generate_acronyms  #  Regenerate docs/acronyms.txt"
	$(PYTHON) tools/generate_acronym_lists.py

.PHONY: generate_glossary
generate_glossary:
	@echo "generate_glossary  #  Regenerate docs/glossary.md from docs/glossary.yaml"
	docindex generate-glossary


.PHONY: generate_software_citations
generate_software_citations:
	@echo "generate_software_citations   #  Regenerate docs/software_citations.bib from repository manifests"
	python ./tools/generate_software_citations.py


.PHONY: generate_tables_and_figures
generate_tables_and_figures:
	@echo "generate_tables_and_figures  #  Regenerate docs/acronyms.txt"
	$(PYTHON) ./manage.py aggregate --output .tmp/tables_and_figures.txt


.PHONY: export_synonyms
export_synonyms:
	@echo "export_synonyms  #  Export synonym lists from glossary.yaml into synonyms.yaml"
	docindex export-synonyms

.PHONY: sync_glossary
sync_glossary: export_synonyms generate_glossary
	@echo "sync_glossary  #  Full glossary sync: export synonyms, regenerate glossary.md"
	@echo "  Next step: run 'make meilisearch_update_synonyms' to push to Meilisearch."

.PHONY: meilisearch_update_synonyms
meilisearch_update_synonyms:  # meilisearch_install_python
	@echo "meilisearch_update_synonyms  #  Push synonyms.yaml to all Meilisearch indices"
	docindex update-synonyms


.PHONY: aggregate_data
aggregate_data:
	@echo "aggregate_data  #  Aggregate technical data from documents"
	python3 tools/aggregate_technical_data.py


.PHONY: transform_md_all
transform_md_all: chat_overlays
	@echo "transform_md_all  #  Transform markdown chat exports from chatoverlay to docs"
	$(PYTHON) tools/workflow_transform.py --config docs/_toc.yml

.PHONY: transform_md_data_chats
transform_md_data_chats: chat_overlays
	@echo "transform_md_data_chats  #  Transform markdown chat exports from data/chats to docs"
	transform-md --indir data/chats/ --outdir docs/chats/ --transform-cell-split m1 --out-format=myst,ipynb

.PHONY: chat_overlays
chat_overlays:
	@echo "chat_overlays  #  Build tagged chat source overlays"
	$(PYTHON) data/create_symlinks.py --config docs/_toc.yml --quiet


## Docindex requires MeiliSearch (rust) and/or oxirs:
## - Meilisearch requires setup and a server to be running
## - Oxirs runs an embedded database

.PHONY: meilisearch_start
meilisearch_start:
	@echo "meilisearch_start  #  Start Meilisearch server in container or with binary"
	@if $(PODMAN) ps -a --format '{{.Names}}' 2>/dev/null | grep -q '^meilisearch-dev$$'; then \
		echo "Container exists, starting..."; \
		$(PODMAN) start meilisearch-dev || true; \
	else \
		echo "Creating new container..."; \
		$(PODMAN) run -d -p 7700:7700 -e MEILI_MASTER_KEY=$(MEILI_MASTER_KEY) \
			--name meilisearch-dev sustainablefactory-meilisearch:latest || true; \
	fi
	@sleep 1 && echo "Meilisearch should be starting on localhost:7700..."

.PHONY: meilisearch_stop
meilisearch_stop:
	@echo "meilisearch_stop  #  Stop Meilisearch container"
	$(PODMAN) stop meilisearch-dev 2>/dev/null || true
	$(PODMAN) rm meilisearch-dev 2>/dev/null || true

.PHONY: meilisearch_configure_token
meilisearch_configure_token:
	@echo "meilisearch_configure_token  #  Create a Meilisearch API key using the master key"
	curl \
		-X POST '$(MEILISEARCH_URL)/keys' \
		-H 'Content-Type: application/json' \
		-H 'Authorization: Bearer $(MEILI_MASTER_KEY)' \
		--data-binary '{"name":"Default Key","description":"Key with all permissions for all indexes","actions":["*"],"indexes":["*"],"expiresAt":null}'

.PHONY: meilisearch_build
meilisearch_build:
	@echo "meilisearch_build  #  Build Meilisearch Docker image"
	$(PODMAN) build -f Dockerfile.meilisearch -t sustainablefactory-meilisearch:latest

.PHONY: meilisearch_build_version
meilisearch_build_version:
	@echo "meilisearch_build_version  #  Build Meilisearch image with MEILISEARCH_VERSION=vX.Y.Z"
	@test -n "$(MEILISEARCH_VERSION)" || (echo "Usage: make meilisearch_build_version MEILISEARCH_VERSION=v1.15.2" && exit 1)
	$(PODMAN) build \
		--build-arg MEILISEARCH_VERSION=$(MEILISEARCH_VERSION) \
		--build-arg MEILISEARCH_NO_ANALYTICS=$(MEILISEARCH_NO_ANALYTICS) \
		-f Dockerfile.meilisearch \
		-t sustainablefactory-meilisearch:$(MEILISEARCH_VERSION)

.PHONY: docindex_help
docindex_help:
	@echo "docindex_help       #  Show docindex help"
	$(PYTHON) -m docindex_cli.cli --help

.PHONY: docindex_status
docindex_status:
	@echo "docindex_status       #  Show index status report"
	$(PYTHON) -m docindex_cli.cli status


.PHONY: docindex_index_chats
docindex_index_chats: # docindex_install_python
	@echo "docindex_index_chats  #  Index chat exports to docindex"
	$(PYTHON) -m docindex_cli.cli index-chats --source docs/chats --progress --pipeline

.PHONY: docindex_index_html
docindex_index_html: # docindex_install_python
	@echo "docindex_index_html  #  Index Sphinx HTML to docindex"
	$(PYTHON) -m docindex_cli.cli index-html --source docs/_build/html --exclude tables_and_figures.html --exclude 'chats/*.html' --progress --pipeline

.PHONY: docindex_index_all
docindex_index_all: docindex_index_chats docindex_index_html
	@echo "docindex_index_all  #  Index all sources (chats and HTML)"

.PHONY: docindex_drop_all_indexes
docindex_drop_all_indexes: # docindex_install_python
	@echo "docindex_drop_all_indexes  #  Drop all docindex indexes (non-interactive)"
	$(PYTHON) -m docindex_cli.cli delete-index --index all --confirm
	$(PYTHON) -m docindex_cli.cli delete-index --index chats --confirm
	$(PYTHON) -m docindex_cli.cli delete-index --index sphinx --confirm

.PHONY: docindex_search
docindex_search: # docindex_install_python
	@echo "docindex_search  #  Search docindex (interactive)"
	$(PYTHON) -m docindex_cli.cli search --index all

.PHONY: docindex_install_python
docindex_install_python:
	@echo "docindex_install_python  #  Install docindex components (INSTALLER=$(INSTALLER), PYTHON=$(PYTHON))"
	@if [ "$(INSTALLER)" = "uv" ]; then \
		uv pip install --python "$(PYTHON)" -r requirements-docindex.txt; \
	elif [ "$(INSTALLER)" = "pip" ]; then \
		"$(PYTHON)" -m pip install -r requirements-docindex.txt; \
	else \
		if command -v uv >/dev/null 2>&1; then \
			uv pip install --python "$(PYTHON)" -r requirements-docindex.txt; \
		else \
			"$(PYTHON)" -m pip install -r requirements-docindex.txt; \
		fi; \
	fi


.PHONY: meilisearch_setup_subuids
meilisearch_setup_subuids:
	@echo "meilisearch_setup_subuids  #  Add subuid/subgid entries for rootless Podman in devcontainer"
	@USER_NAME=$$(id -un); \
	RANGE_START=100000; RANGE_END=165535; RANGE_COUNT=65536; \
	echo "Setting up subordinate UID/GID mappings for: $$USER_NAME"; \
	echo "Requested range: $$RANGE_START-$$RANGE_END (count=$$RANGE_COUNT)"; \
	\
	echo "--- Checking /etc/subuid ---"; \
	if [ -f /etc/subuid ]; then \
		OVERLAPS=$$(awk -F: -v start="$$RANGE_START" -v end="$$RANGE_END" \
			'{ s=int($$2); c=int($$3); e=s+c-1; if (s<=end && e>=start) print $$0 }' /etc/subuid); \
		if [ -n "$$OVERLAPS" ]; then \
			echo "WARNING: existing subuid entries overlap with $$RANGE_START-$$RANGE_END:"; \
			echo "$$OVERLAPS"; \
		else \
			echo "No overlapping subuid ranges found."; \
		fi; \
	fi; \
	if ! grep -q "^$$USER_NAME:" /etc/subuid 2>/dev/null; then \
		sudo usermod --add-subuids "$$RANGE_START-$$RANGE_END" "$$USER_NAME" && \
		echo "Added subuid range $$RANGE_START-$$RANGE_END for $$USER_NAME"; \
	else \
		echo "subuid entry already exists for $$USER_NAME:"; \
		grep "^$$USER_NAME:" /etc/subuid; \
	fi; \
	\
	echo "--- Checking /etc/subgid ---"; \
	if [ -f /etc/subgid ]; then \
		OVERLAPS=$$(awk -F: -v start="$$RANGE_START" -v end="$$RANGE_END" \
			'{ s=int($$2); c=int($$3); e=s+c-1; if (s<=end && e>=start) print $$0 }' /etc/subgid); \
		if [ -n "$$OVERLAPS" ]; then \
			echo "WARNING: existing subgid entries overlap with $$RANGE_START-$$RANGE_END:"; \
			echo "$$OVERLAPS"; \
		else \
			echo "No overlapping subgid ranges found."; \
		fi; \
	fi; \
	if ! grep -q "^$$USER_NAME:" /etc/subgid 2>/dev/null; then \
		sudo usermod --add-subgids "$$RANGE_START-$$RANGE_END" "$$USER_NAME" && \
		echo "Added subgid range $$RANGE_START-$$RANGE_END for $$USER_NAME"; \
	else \
		echo "subgid entry already exists for $$USER_NAME:"; \
		grep "^$$USER_NAME:" /etc/subgid; \
	fi
	@echo "--- Final state ---"
	@echo "Current /etc/subuid:"; cat /etc/subuid
	@echo "Current /etc/subgid:"; cat /etc/subgid
	@echo "Run 'podman system migrate' if Podman was already used before this change."


.PHONY: update_schemadir
update_schemadir:
	@echo "update_schemadir  #  Update RDF schemas using schematool"
	schematool



.PHONY: build
build:
	@echo "build  #  Full build pipeline (aggregate data, transform markdown, build docs)"
	$(MAKE) transform_md_all docs

.PHONY: build_with_search
build_with_search:
	@echo "build_with_search  #  Build docs and index to Meilisearch"
	$(MAKE) build meilisearch_index_html


.PHONY: test
test:
	@echo "test  #  Run test suite"
	$(MAKE) pytest

.PHONY: pytest
pytest:
	@echo "pytest  #  Run pytest with coverage report"
	COLUMNS=999 pytest --cov=. --cov-report=term-missing tests/


.PHONY: e2etest
e2etest:
	@echo "e2etest  #  Run end-to-end tests with Playwright"
	./e2etest.sh --on-host


HTTP_SERVER_PORT_PY=18088

.PHONY: serve
serve:
	@echo "serve      #  Serve the docs"
	$(MAKE) serve_vite

.PHONY: serve_npm
serve_npm:
	@echo "serve_npm  #  Serve docs with npm run dev (vite)"
	npm run dev

.PHONY: serve_vite
serve_vite:
	@echo "serve_vite #  Serve docs with vite"
	npm run dev

.PHONY: serve_py
serve_py:
	@echo "serve_py    #  Serve docs with HTTP server on port HTTP_SERVER_PORT=18088"
	(type -a tree && tree -a -L 2 ./docs/_build/html) || true
	python3 -m http.server ${HTTP_SERVER_PORT_PY} --directory docs/_build/html


TEQUILA_BACKENDS_ALL ?= signals,qulacs,cirq,qiskit
TEQUILA_BACKENDS_CUDAQ ?= signals,qulacs,cudaq
TEQUILA_BACKENDS ?= signals

TEQUILA_MAX_RAM_GB ?= 12
TEQUILA_MAX_RAM_GB_QUICK ?= 4

TEQUILA_TEST_SUITE=all

TEQUILA_REPORTS_DIR?=./docs/reports/tequila

TEQUILA_REPORT_JSON=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:${TEQUILA_TEST_SUITE}__max:${TEQUILA_MAX_RAM_GB}__backends:${TEQUILA_BACKENDS_ALL}.json
TEQUILA_REPORT_MDMD=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:${TEQUILA_TEST_SUITE}__max:${TEQUILA_MAX_RAM_GB}__backends:${TEQUILA_BACKENDS_ALL}.md
TEQUILA_REPORT_JSON_QUICK=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:quick__max:${TEQUILA_MAX_RAM_GB_QUICK}__backends:${TEQUILA_BACKENDS}.json
TEQUILA_REPORT_MDMD_QUICK=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:quick__max:${TEQUILA_MAX_RAM_GB_QUICK}__backends:${TEQUILA_BACKENDS}.md
TEQUILA_REPORT_JSON_CUDAQ=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:quick__max:${TEQUILA_MAX_RAM_GB_QUICK}__backends:${TEQUILA_BACKENDS_CUDAQ}.json
TEQUILA_REPORT_MDMD_CUDAQ=${TEQUILA_REPORTS_DIR}/tequila_simulator_benchmark__suite:quick__max:${TEQUILA_MAX_RAM_GB_QUICK}__backends:${TEQUILA_BACKENDS_CUDAQ}.md

# --suite {all,quick,dense,memory-wall,chemistry,vqe,plucker}
.PHONY: test-tequila-all
test-tequila-all:
	mkdir -p ${TEQUILA_REPORTS_DIR}
	python -m tequila.simulators.simulator_signals -v --log-level=DEBUG \
		--json-out ${TEQUILA_REPORT_JSON} \
		--markdown-out ${TEQUILA_REPORT_MDMD} \
		--suite=${TEQUILA_TEST_SUITE} \
		--max-dense-ram-gb=${TEQUILA_MAX_RAM_GB} \
		--backends=${TEQUILA_BACKENDS_ALL}
	# ${TEQUILA_REPORT_JSON}
	# ${TEQUILA_REPORT_MDMD}

.PHONY: test-tequila-quick
test-tequila-quick:
	mkdir -p ${TEQUILA_REPORTS_DIR}
	python -m tequila.simulators.simulator_signals -v --log-level=DEBUG \
		--json-out ${TEQUILA_REPORT_JSON_QUICK} \
		--markdown-out ${TEQUILA_REPORT_MDMD_QUICK} \
		--max-dense-ram-gb=${TEQUILA_MAX_RAM_GB_QUICK} \
		--quick \
		--backends=${TEQUILA_BACKENDS}
	# ${TEQUILA_REPORT_JSON_QUICK}
	# ${TEQUILA_REPORT_MDMD_QUICK}

.PHONY: test-tequila-cudaq
test-tequila-cudaq:
	mkdir -p ${TEQUILA_REPORTS_DIR}
	python -m tequila.simulators.simulator_signals -v --log-level=DEBUG \
		--json-out ${TEQUILA_REPORT_JSON_CUDAQ} \
		--markdown-out ${TEQUILA_REPORT_MDMD_CUDAQ} \
		--max-dense-ram-gb=${TEQUILA_MAX_RAM_GB_QUICK} \
		--quick \
		--backends=${TEQUILA_BACKENDS_CUDAQ}
	# ${TEQUILA_REPORT_JSON_CUDAQ}
	# ${TEQUILA_REPORT_MDMD_CUDAQ}

.PHONY: patch-css
patch-css:
	$(MAKE) -C src/wrd_sphinx_theme localcss
	cp src/wrd_sphinx_theme/wrd_sphinx_theme/template/static/css/custom.css docs/_build/html/_static/css/
	cp src/wrd_sphinx_theme/wrd_sphinx_theme/template/static/css/local.css docs/_build/html/_static/css/

.PHONY: patch-js
patch-js:
	$(MAKE) -C src/wrd_sphinx_theme localjs
	cp src/wrd_sphinx_theme/wrd_sphinx_theme/template/static/js/local.js docs/_build/html/_static/js/

.PHONY: patch-theme
patch-theme: patch-css patch-js

# ==============================================================================
# Quantum Tautochrone Soliton Bus & Quantum Biological Simulation (TSB-6, BIO)
# ==============================================================================
PYTHON_BIN ?= python3
TAUTOCHRONE_SHADERS := \
	web/shaders/tautochrone_fft_radix2.wgsl \
	web/shaders/tautochrone_bpm_step.wgsl \
	web/shaders/tautochrone_oam_reduce.wgsl \
	web/shaders/gksl_mpemba.wgsl

TAUTOCHRONE_PYTESTS := \
	tests/test_tautochrone_soliton_bus_integration.py \
	tests/test_bpm_tautochrone_oam_3d.py \
	tests/test_bpm_oam_superposition.py \
	tests/test_bpm_xpm_calibration.py \
	tests/test_tautochrone_usdz_export.py

BIO_QCI_PYTESTS := \
	tests/test_gr24_repressilator.py \
	tests/test_bio_qci_suite.py \
	tests/test_bio_qci_06.py \
	tests/test_bio_qci_07_quantumgrn.py \
	tests/test_bio_qci_08_epigenetic_bridge.py \
	tests/test_bio_qci_14_amyloid_orbifold.py \
	tests/test_bio_qci_unification_09_to_16.py \
	tests/test_provenance_earl.py

.PHONY: tautochrone_lean
tautochrone_lean:
	cd src/signals && lake build \
		Signals.Bio \
		Signals.SatoGrassmannian.MetaplecticTautochrone \
		Signals.SatoGrassmannian.SegalWilsonGr24 \
		SignalsPending \
		SignalsTests

.PHONY: tautochrone_wgsl
tautochrone_wgsl:
	@if command -v naga >/dev/null 2>&1; then \
		for shader in $(TAUTOCHRONE_SHADERS); do \
			if [ -f "$$shader" ]; then naga --validate "$$shader"; fi; \
		done; \
	else \
		echo "naga not found in PATH; skipping static WGSL check."; \
	fi

.PHONY: tautochrone_rust
tautochrone_rust:
	cd src/signals/numerical_adapter && cargo test --release --lib tautochrone && \
		cargo test --release --test bio_qci_check_figures --test bio_qci_06_check_figures --test bio_qci_unification_check_figures

.PHONY: tautochrone_pyo3
tautochrone_pyo3:
	cd src/signals/numerical_adapter && maturin develop --release --features extension-module

.PHONY: tautochrone_golden
tautochrone_golden:
	$(PYTHON_BIN) scripts/generate_tautochrone_golden.py

.PHONY: tautochrone_pytest
tautochrone_pytest:
	pytest -v $(TAUTOCHRONE_PYTESTS) $(BIO_QCI_PYTESTS)

.PHONY: tautochrone_vitest
tautochrone_vitest:
	@if command -v npx >/dev/null 2>&1; then \
		npx vitest run --config /dev/null web/components/__tests__/TautochroneBpmRunner.test.ts; \
	else \
		echo "npx not found in PATH; skipping Vitest."; \
	fi

.PHONY: tautochrone_golden_rust
tautochrone_golden_rust:
	cd src/signals/numerical_adapter && \
		cargo test --release --test tautochrone_golden_regression -- --nocapture

.PHONY: tautochrone_all
tautochrone_all: \
	tautochrone_lean \
	tautochrone_wgsl \
	tautochrone_rust \
	tautochrone_pyo3 \
	tautochrone_golden \
	tautochrone_pytest \
	tautochrone_vitest \
	tautochrone_golden_rust

.PHONY: tautochrone_fast
tautochrone_fast: \
	tautochrone_lean \
	tautochrone_wgsl \
	tautochrone_rust \
	tautochrone_golden \
	tautochrone_pytest \
	tautochrone_vitest \
	tautochrone_golden_rust

.PHONY: bio_qci_all
bio_qci_all:
	cd src/signals && lake build Signals.Bio
	cd src/signals/numerical_adapter && cargo test --release --test bio_qci_check_figures --test bio_qci_06_check_figures --test bio_qci_unification_check_figures
	pytest -v $(BIO_QCI_PYTESTS)

.PHONY: bio_qci_paper
bio_qci_paper:
	# 1. Lean 4 formal verification (Signals.Bio, Signals.SatoGrassmannian.MetaplecticTautochrone, Signals.Pending)
	cd src/signals && lake build Signals.Bio Signals.SatoGrassmannian.MetaplecticTautochrone Signals.Pending
	cd ../..

	# 2. Rust/PyO3 native tests (hdf5-pure + columnar Vortex/Arrow + GrQscGRN + VRC/Model 17a + SuperradiantBio + WGSL)
	cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --features "hdf5 vortex" bio::
	cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --features "hdf5 vortex" --test tautochrone_golden_regression
	(cd src/signals/numerical_adapter && TMPDIR=/workspaces/sustainablefactory/.tmp \
	maturin develop --release --features "extension-module hdf5 vortex")

	# 3. Extract DREAM3, DREAM4, and DREAM5 open-access datasets via GENECI (Zenodo 13940397 & 17854236)
	geneci extract-data expression-data --database DREAM3 --database DREAM4 --database DREAM5 --output-dir .tmp/dream_data

	# 4. Run GENECI natively with all canonical GR_* Grassmannian techniques (no Docker required)
	geneci infer-network --expression-data src/geneci/examples/input.csv \
	--technique GR_QSCGRN --technique GR_QCI_OSID --technique GR_DREAM --technique GR_LOOP \
	--technique GR_VRC_17A --technique GR_PRODUCT_C --technique GR_ONLINE_HEDGE --technique GR_ONLINE_JEFFREY \
	--output-dir .tmp/geneci_out

	# 5. Full Python pytest validation (28,208-cell QuantumGRN, MADNESS HDF5/Vortex, SuperradiantBio,
	#    DREAM3/4/5 tie-invariant AUROC/AUPR, CausalBench/BEELINE/STREAMLINE/BEELINE-KGC, & Online/Active GR_*)
	pytest -v \
		tests/test_rust_gr_qscgrn_and_madness_io.py \
		tests/test_bio_qci_superradiance.py \
		tests/test_dream345_and_geneci.py \
		tests/test_trajectories_graphrag_kgc_metrics.py \
		tests/test_online_grassmann_grn.py

	# 6. WebGPU / TypeScript coupled MetaplecticTautochrone + GKSL Mpemba chaperonin Vitest suite
	npx vitest run --config /dev/null web/components/__tests__/TautochroneBpmRunner.test.ts

	# 7. Regenerate Sections 2.2, 2.3, 8, and 9.5 summary tables via the named argparse CLI
	python3 -m sustainablefactory.bio.benchmark_cli --suite all --markdown --json-out .tmp/paper2-tables.json
	# Or run individual suites: --suite {dream3,dream4,dream5,streamline,kgc,online}
	python3 -m sustainablefactory.bio.benchmark_cli --suite streamline --markdown
	python3 -m sustainablefactory.bio.benchmark_cli --suite kgc --markdown

# ==============================================================================
# Time Crystals, Optical Time-Reflection (arXiv:2605.15632), & Fresnel-Kirchhoff
# ==============================================================================
.PHONY: time_crystals_lean
time_crystals_lean:
	@echo "time_crystals_lean  #  Build Lean 4 TimeCrystals, Huygens, Superradiance, and test targets"
	cd src/signals && PATH="$(HOME)/.elan/bin:$$PATH" lake build \
		Signals.TimeCrystals Signals.Huygens Signals.Superradiance \
		Signals.QuantumTrajectories Signals.DFT Signals.Pending \
		SignalsTests SignalsPendingTests

.PHONY: time_crystals_rust
time_crystals_rust:
	@echo "time_crystals_rust  #  Run Rust unit tests for time_crystals, double_slit, and superradiance"
	PATH="$(HOME)/.cargo/bin:$$PATH" cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib time_crystals
	PATH="$(HOME)/.cargo/bin:$$PATH" cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib double_slit
	PATH="$(HOME)/.cargo/bin:$$PATH" cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib superradiance

.PHONY: time_crystals_pyo3
time_crystals_pyo3:
	@echo "time_crystals_pyo3  #  Rebuild signals_numerical_adapter PyO3 extension in active venv"
	cd src/signals/numerical_adapter && VIRTUAL_ENV="$(abspath $(dir $(PYTHON))/..)" \
		PATH="$(HOME)/.cargo/bin:$(abspath $(dir $(PYTHON))):$$PATH" \
		TMPDIR="$(abspath .tmp)" maturin develop --release --features extension-module

.PHONY: time_crystals_pytest
time_crystals_pytest:
	@echo "time_crystals_pytest  #  Run SymPy/mpmath/PyO3 and MyST math-hygiene pytest checks"
	$(PYTHON) -m pytest -v \
		tests/test_time_crystals.py \
		tests/test_superradiance.py \
		tests/test_markdown_display_math_spacing.py \
		tests/test_markdown_table_math_pipes.py

.PHONY: time_crystals_paper
time_crystals_paper:
	@echo "time_crystals_paper  #  Run factored validation pipeline in sustainablefactory.time_crystals"
	$(PYTHON) -m sustainablefactory.time_crystals --json-out .tmp/time-crystals-validation.json

# ==============================================================================
# Carbon-Based Materials (rGO-polyCBD, RTG/RPG, LCS) for QC & Time Crystals
# ==============================================================================
.PHONY: carbon_qc_tc_lean
carbon_qc_tc_lean:
	@echo "carbon_qc_tc_lean  #  Build Lean 4 CarbonMaterialsQCTC and coupled targets"
	cd src/signals && PATH="$(HOME)/.elan/bin:$$PATH" lake build \
		Signals.CarbonMaterialsQCTC Signals.TimeCrystals Signals.Nanolithography \
		Signals.SolitonBus Signals.Superradiance Signals.QuantumCausalInference \
		Signals.DFT Signals.EMT Signals.Pending SignalsTests SignalsPendingTests

.PHONY: carbon_qc_tc_rust
carbon_qc_tc_rust:
	@echo "carbon_qc_tc_rust  #  Run Rust unit tests for carbon_qc_tc and time_crystals"
	PATH="$(HOME)/.cargo/bin:$$PATH" cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib carbon_qc_tc
	PATH="$(HOME)/.cargo/bin:$$PATH" cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib time_crystals

.PHONY: carbon_qc_tc_pyo3
carbon_qc_tc_pyo3:
	@echo "carbon_qc_tc_pyo3  #  Rebuild signals_numerical_adapter PyO3 extension in active venv"
	cd src/signals/numerical_adapter && VIRTUAL_ENV="$(abspath $(dir $(PYTHON))/..)" \
		PATH="$(HOME)/.cargo/bin:$(abspath $(dir $(PYTHON))):$$PATH" \
		TMPDIR="$(abspath .tmp)" maturin develop --release --features extension-module

.PHONY: carbon_qc_tc_pytest
carbon_qc_tc_pytest:
	@echo "carbon_qc_tc_pytest  #  Run SymPy/mpmath/PyO3 and MyST math-hygiene pytest checks"
	$(PYTHON) -m pytest -v \
		tests/test_carbon_qc_tc.py \
		tests/test_time_crystals.py \
		tests/test_markdown_display_math_spacing.py \
		tests/test_markdown_table_math_pipes.py

.PHONY: carbon_qc_tc_paper
carbon_qc_tc_paper:
	@echo "carbon_qc_tc_paper  #  Run factored validation pipeline in sustainablefactory.carbon_qc_tc"
	$(PYTHON) -m sustainablefactory.carbon_qc_tc --json-out .tmp/carbon-qc-tc-validation.json

serve-particlewavefluid:
	cd src/particlewavefluid/src/subwaysim2 && npm run dev