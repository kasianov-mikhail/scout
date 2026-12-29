#!/usr/bin/env bash
set -euo pipefail

case "${1:?Expected job or pr}" in
    job)
        # Gates and cancellations carry no build or test verdict.
        jq -r '
          [.[] | select(.conclusion == "failure" and (.name | startswith("test-ios-")))
            | select(any(.steps[]?; .conclusion == "failure" and
              (.name == "Report a build failure" or .name == "Report test failures")))
            | .id][0] // empty
        '
        ;;
    pr)
        jq -c --arg sha "${2:?Expected head SHA}" --arg repo "${3:?Expected repository}" '
          [.[] | select(.state == "open" and .draft == false and .base.ref == "main"
            and .head.ref != "main" and .head.sha == $sha and .head.repo.full_name == $repo
            and any(.labels[]?; .name == "autofix"))]
          | if length == 1 then .[0] else empty end
        '
        ;;
    *)
        exit 2
        ;;
esac
