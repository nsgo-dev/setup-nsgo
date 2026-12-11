#!/usr/bin/env bash
# fetch.sh list: asks nsgo fetch which pinned archives the targets need, points NSGO_DOWNLOADS_DIR at a directory of the runner's and names the cache for that list.
# fetch.sh download: downloads each listed archive the directory does not already hold with its pinned checksum.
set -euo pipefail

fail() {
  echo "::error::setup-nsgo: $*" >&2
  exit 1
}

emit_output() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"
  fi
}

sha256_of() {
  if command -v sha256sum > /dev/null 2>&1; then
    sha256sum "$1" | awk '{print tolower($1)}'
  elif command -v shasum > /dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print tolower($1)}'
  else
    openssl dgst -sha256 "$1" | awk '{print tolower($NF)}'
  fi
}

work_root="${RUNNER_TEMP:-/tmp}"
list="${work_root}/setup-nsgo-fetch.tsv"

case "${1:-}" in
  list)
    targets="$(printf '%s' "${NSGO_FETCH:-}" | tr -s ' \t\r\n' ',' | sed 's/,,*/,/g; s/^,//; s/,$//')"
    [ -n "$targets" ] || fail "fetch names no targets"
    [[ "$targets" =~ ^[A-Za-z0-9_,]+$ ]] || fail "invalid fetch targets '${NSGO_FETCH}'"

    nsgo_bin="${NSGO_INSTALL_DIR:?NSGO_INSTALL_DIR is required}/nsgo"
    (cd "${NSGO_WORKING_DIRECTORY:-.}" && "$nsgo_bin" fetch -target "$targets") > "$list" ||
      fail "nsgo fetch -target ${targets} failed"

    dir="${RUNNER_TOOL_CACHE:-$work_root}/nsgo-downloads"
    mkdir -p "$dir"
    [ -z "${GITHUB_ENV:-}" ] || printf 'NSGO_DOWNLOADS_DIR=%s\n' "$dir" >> "$GITHUB_ENV"

    count="$(grep -c . "$list" || true)"
    echo "nsgo fetch -target ${targets}: ${count} archives"
    emit_output "downloads-dir" "$dir"
    emit_output "count" "$count"
    emit_output "cache-key" "setup-nsgo-downloads-$(uname -s)-$(sha256_of "$list" | cut -c1-16)"
    emit_output "cache-restore-key" "setup-nsgo-downloads-$(uname -s)-"
    ;;
  download)
    dir="${NSGO_DOWNLOADS_DIR:?NSGO_DOWNLOADS_DIR is required}"
    [ -f "$list" ] || fail "no fetch list at ${list}"
    curl_opts=(--proto '=https' --tlsv1.2 -fsSL --retry 5 --retry-delay 2 --retry-connrefused --connect-timeout 15)
    while IFS=$'\t' read -r name url sum; do
      [ -n "$name" ] || continue
      [[ "$name" != */* && "$name" != .* ]] || fail "nsgo fetch listed an unsafe file name '${name}'"
      file="${dir}/${name}"
      if [ -f "$file" ] && [ "$(sha256_of "$file")" = "$sum" ]; then
        continue
      fi
      echo "Downloading ${url}"
      curl "${curl_opts[@]}" "$url" -o "${file}.part" || fail "could not download ${url}"
      actual="$(sha256_of "${file}.part")"
      if [ "$actual" != "$sum" ]; then
        rm -f "${file}.part"
        fail "SHA-256 mismatch for ${name}: expected ${sum}, got ${actual}"
      fi
      mv -f "${file}.part" "$file"
    done < "$list"
    ;;
  *)
    fail "usage: fetch.sh list|download"
    ;;
esac
