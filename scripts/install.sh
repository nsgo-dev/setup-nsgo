#!/usr/bin/env bash
# Downloads and verifies the resolved nsgo archive unless the install directory already holds it, and puts nsgo on PATH.
set -euo pipefail

REPOSITORY="nsgo-dev/nsgo"

fail() {
  echo "::error::setup-nsgo: $*" >&2
  exit 1
}

emit_output() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"
  fi
}

tag="${NSGO_TAG:?NSGO_TAG is required}"
source="${NSGO_SOURCE:-release}"
asset="${NSGO_ASSET:-}"
install_dir="${NSGO_INSTALL_DIR:?NSGO_INSTALL_DIR is required}"
local_hit="${NSGO_LOCAL_HIT:-false}"
cache_hit="${NSGO_CACHE_HIT:-false}"

nsgo_bin="${install_dir}/nsgo"

sha256_of() {
  if command -v sha256sum > /dev/null 2>&1; then
    sha256sum "$1" | awk '{print tolower($1)}'
  elif command -v shasum > /dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print tolower($1)}'
  elif command -v openssl > /dev/null 2>&1; then
    openssl dgst -sha256 "$1" | awk '{print tolower($NF)}'
  else
    fail "no SHA-256 tool found (expected sha256sum, shasum or openssl)"
  fi
}

if [ ! -x "$nsgo_bin" ] && [ "$source" = "module" ]; then
  # The same build go tool nsgo makes in this module, so its version is the pin and it does not delegate.
  echo "Building nsgo ${tag} from the module in ${NSGO_WORKING_DIRECTORY:-.}"
  mkdir -p "$install_dir"
  (cd "${NSGO_WORKING_DIRECTORY:-.}" && go build -o "${nsgo_bin}.tmp" "github.com/nsgo-dev/nsgo/cmd/nsgo") ||
    fail "could not build github.com/nsgo-dev/nsgo/cmd/nsgo in ${NSGO_WORKING_DIRECTORY:-.}"
  mv -f "${nsgo_bin}.tmp" "$nsgo_bin"
elif [ ! -x "$nsgo_bin" ]; then
  [ -n "$asset" ] || fail "NSGO_ASSET is required"
  base="https://github.com/${REPOSITORY}/releases/download/${tag}"
  work="$(mktemp -d "${RUNNER_TEMP:-/tmp}/setup-nsgo.XXXXXX")"
  trap 'rm -rf "$work"' EXIT

  curl_opts=(--proto '=https' --tlsv1.2 -fsSL --retry 5 --retry-delay 2 --retry-connrefused --connect-timeout 15)

  echo "Downloading ${base}/${asset}"
  # checksums.txt is small; fetching it alongside the archive hides its round trip.
  curl "${curl_opts[@]}" "${base}/checksums.txt" -o "${work}/checksums.txt" &
  sums_pid=$!
  if ! curl "${curl_opts[@]}" "${base}/${asset}" -o "${work}/${asset}"; then
    wait "$sums_pid" 2> /dev/null || true
    fail "could not download ${base}/${asset}"
  fi
  wait "$sums_pid" || fail "could not download ${base}/checksums.txt"

  expected="$(awk -v a="$asset" '$2 == a || $2 == "*" a {print tolower($1); exit}' "${work}/checksums.txt")"
  [ -n "$expected" ] || fail "checksums.txt of ${tag} lists no ${asset}"
  actual="$(sha256_of "${work}/${asset}")"
  [ "$actual" = "$expected" ] || fail "SHA-256 mismatch for ${asset}: expected ${expected}, got ${actual}"

  extract="${work}/extract"
  mkdir -p "$extract"
  tar -xzf "${work}/${asset}" -C "$extract" || fail "could not extract ${asset}"
  [ -f "${extract}/nsgo" ] || fail "${asset} holds no nsgo"
  chmod +x "${extract}/nsgo"

  mkdir -p "$(dirname "$install_dir")"
  rm -rf "$install_dir"
  # Another job on the same self-hosted runner may have installed the same release meanwhile.
  if ! mv "$extract" "$install_dir" 2> /dev/null && [ ! -x "$nsgo_bin" ]; then
    fail "could not install nsgo into ${install_dir}"
  fi
else
  echo "Using cached nsgo at ${install_dir}"
fi

if [ -n "${GITHUB_PATH:-}" ]; then
  printf '%s\n' "$install_dir" >> "$GITHUB_PATH"
fi

# NSGO_NO_DELEGATE keeps nsgo version from running a module's own nsgo when the working directory pins another one.
full_version="$(NSGO_NO_DELEGATE=1 "$nsgo_bin" version)"
echo "$full_version"
short_version="$(printf '%s' "$full_version" | awk '{print $2}')"
short_version="${short_version#v}"

effective_hit="false"
if [ "$local_hit" = "true" ] || [ "$cache_hit" = "true" ]; then
  effective_hit="true"
fi

emit_output "version" "$short_version"
emit_output "nsgo-version" "$full_version"
emit_output "cache-hit" "$effective_hit"
