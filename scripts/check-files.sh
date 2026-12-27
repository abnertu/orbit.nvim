#!/usr/bin/env nix-shell
#!nix-shell -i bash --pure
#!nix-shell -I nixpkgs=https://github.com/NixOS/nixpkgs/archive/dc6ea0273c338051f4e9a3cbfc6f6525e1a04aa0.tar.gz
#!nix-shell -p actionlint git jq just luajitPackages.luacheck rumdl shellcheck shfmt taplo ts_query_ls vim-vint yamlfmt yamllint
# shellcheck shell=bash
#
# Check the tracked files of each language. The header pins each tool.
# StyLua is not here: `just check-format` runs it on Linux and Windows.
# This is Bash and not Lua, because nix-shell starts it and Windows has no Nix.
#
# Usage: scripts/check-files.sh [--fix]
#
# --fix formats the files instead.
set -euo pipefail
cd "$(dirname "$0")/.."
export RUST_LOG=warn # Taplo otherwise logs each file.

# List the files of one language in the array FILES. No file is an error, because
# a tool without input reports success.
files() {
  mapfile -t FILES < <(git ls-files -co --exclude-standard -- "$@")

  if ((${#FILES[@]} == 0)); then
    echo "check-files.sh: no $* file" >&2
    exit 1
  fi
}

files '*.md' && markdown=("${FILES[@]}")
files '*.sh' && shell=("${FILES[@]}")
files '*.yml' .yamlfmt && yaml=("${FILES[@]}")
files '*.toml' && toml=("${FILES[@]}")
files '*.vim' && vim=("${FILES[@]}")
files '*.scm' && queries=("${FILES[@]}")
# The Markdown query keeps the layout of its upstream file, so a diff stays small.
files '*.scm' ':!lua/orbit/modules/markdown' && own_queries=("${FILES[@]}")
# Lazy writes the lock, and `just schema` compares the generated schema.
files '*.json' ':!lazy-lock.json' ':!settings.schema.json' && json=("${FILES[@]}")

if [[ ${1:-} == --fix ]]; then
  rumdl fmt --no-cache "${markdown[@]}"
  shfmt --write "${shell[@]}"
  yamlfmt "${yaml[@]}"
  taplo fmt "${toml[@]}"
  ts_query_ls format "${own_queries[@]}"
  just --unstable --fmt

  for file in "${json[@]}"; do
    formatted=$(jq . "$file")
    printf '%s\n' "$formatted" >"$file"
  done

  exit
elif (($#)); then
  echo "usage: scripts/check-files.sh [--fix]" >&2
  exit 2
fi

failed=0

# Run each check, so that one run lists all findings.
run() {
  printf '== %s\n' "${*:1:2}"
  "$@" || failed=1
}

run luacheck --quiet . .luacheckrc
run rumdl fmt --no-cache --check "${markdown[@]}"
# This also checks each relative link and its anchor (MD057 and MD051).
run rumdl check --no-cache "${markdown[@]}"
run shfmt --diff "${shell[@]}"
run shellcheck "${shell[@]}"
run yamlfmt -lint "${yaml[@]}"
run yamllint --strict "${yaml[@]}"
run actionlint
run taplo fmt --check "${toml[@]}"
run taplo lint "${toml[@]}"
run ts_query_ls format --check "${own_queries[@]}"
run ts_query_ls lint --config '{}' "${queries[@]}"
# Vim script has no formatter in common use.
run vint "${vim[@]}"
run just --unstable --fmt --check

for file in "${json[@]}"; do
  echo "== jq $file"
  diff "$file" <(jq . "$file") || failed=1
done

exit "$failed"
