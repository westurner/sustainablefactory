#!/bin/sh

git_generate_commit_graph() {
    ## update the cached commit graph in order to increase local git performance

    (set -x; PWD=${PWD}; git commit-graph write --reachable)
}

git_generate_commit_graph__main() {
    git_generate_commit_graph
}

git_generate_commit_graph__main
