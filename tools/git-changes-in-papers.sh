#!/bin/sh


DEFAULT_DOCNAME="docs/grassmannian-unification-applications-roadmap-paper.md"
DEFAULT_MATCH_GLOBS="docs/*-paper.md"

git_changes_in_papers() {
    ## print the changes in globs ($2) since docname ($1) was last modified in git

    docname=${1:-"${DEFAULT_DOCNAME}"}
    globs=${2:-"${DEFAULT_MATCH_GLOBS}"}
    test -n "${docname}" || (echo 'ERROR: docname $1 must be specified' && return 2)
    test -n "${globs}" || (echo 'ERROR: globs $2 must be specified' && return 3)

    unif_most_recent=$(git log -l1 --format=%H "${docname}" | head -n1)
    test -n "${unif_most_recent}" || (echo 'ERROR: docname $1 must be specified' && return 2)

    (set -x; unif_most_recent="$unif_most_recent")
    (git log "$unif_most_recent"..HEAD --date=iso-strict --numstat \
        \
        ${globs})
}

git_changes_in_papers__main() {
    git_changes_in_papers "${@}"
}

git_changes_in_papers__main "${@}"