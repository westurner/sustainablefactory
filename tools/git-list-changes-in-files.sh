#!/bin/sh
### git-list-changes-in-files.sh

main() {
  hide_commit=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --hide-commit)
        hide_commit=1
        ;;
      -h|--help)
        printf 'Usage: %s [--hide-commit]\n' "$0"
        return 0
        ;;
      --)
        shift
        break
        ;;
      *)
        printf 'Unknown argument: %s\nUsage: %s [--hide-commit]\n' "$1" "$0" >&2
        return 2
        ;;
    esac
    shift
  done

  if [ "$#" -gt 0 ]; then
    printf 'Unexpected positional argument: %s\nUsage: %s [--hide-commit]\n' "$1" "$0" >&2
    return 2
  fi

  if [ "$hide_commit" -eq 1 ]; then
    format='%ad'
  else
    format='%ad %h'
  fi

  git log --diff-filter=A --format="$format" --date=iso-strict --name-only -- 'docs/*.md' |
    awk -v hide_commit="$hide_commit" '
      NF == 0 { next }
      /^[0-9][0-9][0-9][0-9]-/ { date = $1; commit = $2; next }
      hide_commit { print date, $0; next }
      { print date, commit, $0 }
    ' |
    sort | tee docs_md_by_date_added_to_git.txt
}

main "$@"