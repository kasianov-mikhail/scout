#!/usr/bin/env bash
set -euo pipefail

base=${1:?Expected base commit}
patch=${2:?Expected patch file}

# Use a disposable index so the publishing job never checks out PR files.
index_dir=$(mktemp -d)
trap 'rm -rf "$index_dir"' EXIT
export GIT_INDEX_FILE="$index_dir/index"
git read-tree "$base"
git apply --cached -- "$patch"
git diff --cached --check "$base"

git diff --cached --numstat --no-renames "$base" > "$index_dir/stats"
if grep -q $'^-\t-\t' "$index_dir/stats"; then
    echo "::error::Autofix requires a text patch."
    exit 1
fi

git diff --cached --raw --no-renames -z "$base" > "$index_dir/changes"
while IFS= read -r -d '' metadata && IFS= read -r -d '' path; do
    case "$metadata:$path" in
        ':100644 100644 '*' M:Sources/'*.swift) ;;
        *)
            echo "::error::Autofix may only modify existing regular Swift source files."
            exit 1
            ;;
    esac
done < "$index_dir/changes"

tree=$(git write-tree)
if [[ "$tree" == "$(git rev-parse "$base^{tree}")" ]]; then
    echo "::error::The autofix patch is empty."
    exit 1
fi

git -c user.name='Scout CI' -c user.email='scout-ci@users.noreply.github.com' \
    commit-tree "$tree" -p "$base" -m 'Fix Scout CI' -m 'Scout-CI-Autofix: true'
