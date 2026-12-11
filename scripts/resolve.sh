#!/usr/bin/env bash
# Resolves the requested NSGo release to a tag, the asset for this runner and the install directory and cache keys, without downloading anything.
set -euo pipefail

REPOSITORY="nsgo-dev/nsgo"
MODULE="github.com/nsgo-dev/nsgo"

fail() {
  echo "::error::setup-nsgo: $*" >&2
  exit 1
}

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

emit_output() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"
  fi
}

sha256_of_stdin() {
  if command -v sha256sum > /dev/null 2>&1; then
    sha256sum | awk '{print $1}'
  elif command -v shasum > /dev/null 2>&1; then
    shasum -a 256 | awk '{print $1}'
  else
    openssl dgst -sha256 | awk '{print $NF}'
  fi
}

curl_opts=(
  --proto '=https'
  --tlsv1.2
  --retry 5
  --retry-delay 2
  --retry-connrefused
  --connect-timeout 15
)

# ---- 1. Host platform, as the release archives name it ----
os="$(uname -s)"
arch="$(uname -m)"
# Apple silicon even from a shell running under Rosetta.
if [ "$os" = "Darwin" ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = "1" ]; then
  arch="arm64"
fi
case "$os/$arch" in
  Darwin/arm64) platform="darwin_arm64" ;;
  Darwin/x86_64) platform="darwin_amd64" ;;
  Linux/x86_64 | Linux/amd64) platform="linux_amd64" ;;
  Linux/aarch64 | Linux/arm64) platform="linux_arm64" ;;
  *) fail "no prebuilt nsgo for $os $arch" ;;
esac

# ---- 2. Requested version ----
raw_version="$(trim "${NSGO_INPUT_VERSION:-}")"
if [ -z "$raw_version" ]; then
  if [ "${NSGO_ACTION_REF:-}" = "nightly" ]; then
    raw_version="nightly"
  else
    raw_version="stable"
  fi
fi

# list_releases prints "<tag> <prerelease>" for each published release, newest first, a page at a time.
list_releases() {
  local page="$1"
  local headers=(-H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")
  if [ -n "${NSGO_GITHUB_TOKEN:-}" ]; then
    headers+=(-H "Authorization: Bearer ${NSGO_GITHUB_TOKEN}")
  fi
  local body
  body="$(curl "${curl_opts[@]}" -fsSL "${headers[@]}" \
    "https://api.github.com/repos/${REPOSITORY}/releases?per_page=100&page=${page}")" ||
    fail "could not list the releases of ${REPOSITORY} while resolving '${raw_version}'"
  if command -v jq > /dev/null 2>&1; then
    printf '%s' "$body" | jq -r '.[] | select(.draft == false) | "\(.tag_name) \(.prerelease)"'
  elif command -v python3 > /dev/null 2>&1; then
    printf '%s' "$body" | python3 -c '
import json, sys
for r in json.load(sys.stdin):
    if not r.get("draft") and r.get("tag_name"):
        print(r["tag_name"], "true" if r.get("prerelease") else "false")
'
  else
    fail "resolving '${raw_version}' needs jq or python3"
  fi
}

resolve_latest_stable() {
  local redirect attempt
  for attempt in 1 2 3 4 5; do
    redirect="$(curl "${curl_opts[@]}" -fsSI -o /dev/null -w '%{redirect_url}' \
      "https://github.com/${REPOSITORY}/releases/latest" 2> /dev/null || true)"
    case "$redirect" in
      */releases/tag/?*)
        printf '%s' "${redirect##*/releases/tag/}"
        return 0
        ;;
    esac
    [ "$attempt" -eq 5 ] || sleep "$attempt"
  done
  fail "could not resolve the latest NSGo release from https://github.com/${REPOSITORY}/releases/latest"
}

# Nightly builds are prereleases tagged vX.Y.Z-nightly.YYYYMMDD; the API lists the newest first.
resolve_nightly() {
  local page tags
  for page in 1 2 3; do
    tags="$(list_releases "$page")"
    [ -n "$tags" ] || break
    local tag
    tag="$(printf '%s\n' "$tags" | awk '$2 == "true" && $1 ~ /-nightly\./ {print $1; exit}')"
    if [ -n "$tag" ]; then
      printf '%s' "$tag"
      return 0
    fi
  done
  fail "no nightly NSGo release found"
}

# resolve_partial prints the highest release X.Y.Z under the prefix X or X.Y; every page is read, since a patch release of an older line can be listed after newer ones.
resolve_partial() {
  local prefix="$1" page tags all="" rest best
  case "$prefix" in
    *.*) rest='\.[0-9]+$' ;;
    *) rest='\.[0-9]+\.[0-9]+$' ;;
  esac
  for page in 1 2 3 4 5; do
    tags="$(list_releases "$page")"
    all="${all}${tags}"$'\n'
    [ "$(printf '%s' "$tags" | grep -c .)" -ge 100 ] || break
  done
  best="$(printf '%s' "$all" |
    awk '$2 == "false" {print $1}' |
    grep -E "^v${prefix//./\\.}${rest}" |
    sed 's/^v//' | sort -t. -k1,1nr -k2,2nr -k3,3nr | head -n 1 || true)"
  [ -n "$best" ] || fail "no NSGo release found matching '${raw_version}'"
  printf 'v%s' "$best"
}

# go_mod_pin prints what nsgo's own delegation (cmd/nsgo/delegate.go) reads from the module in the working directory, as "<required> <path> <version>": the required version, and the module path and version of the replacement for the required one or for every version, "-" where there is none; a replacement by a directory has a path but no version.
go_mod_pin() {
  local gomod="${NSGO_WORKING_DIRECTORY:-.}/go.mod"
  [ -f "$gomod" ] || fail "version 'go.mod' needs ${gomod}"
  awk -v mod="$MODULE" '
    { sub(/\/\/.*/, "") }
    /^[[:space:]]*require[[:space:]]*\(/ { block = "require"; next }
    /^[[:space:]]*replace[[:space:]]*\(/ { block = "replace"; next }
    block != "" && /^[[:space:]]*\)/ { block = ""; next }
    {
      kind = block
      if ($1 == "require" || $1 == "replace") { kind = $1; sub(/^[[:space:]]*(require|replace)[[:space:]]+/, "") }
      if ($1 != mod) next
      if (kind == "require" && $2 ~ /^v/) required = $2
      if (kind == "replace") {
        arrow = ($2 == "=>") ? 2 : 3
        replaces[++n] = (arrow == 2 ? "" : $2) SUBSEP $(arrow + 1) SUBSEP $(arrow + 2)
      }
    }
    END {
      if (required == "") required = "-"
      for (i = 1; i <= n; i++) {
        split(replaces[i], r, SUBSEP)
        if (r[1] == "" || r[1] == required) { print required, r[2], (r[3] == "" ? "-" : r[3]); exit }
      }
      print required, "-", "-"
    }
  ' "$gomod"
}

exact_re='^v?[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$'
# A pseudo-version names a commit, which has no prebuilt release.
pseudo_re='[0-9]{14}-[0-9a-f]{12}$'

tag=""
channel=""
source="release"
module_cacheable="false"
case "$raw_version" in
  stable | latest)
    channel="stable"
    tag="$(resolve_latest_stable)"
    ;;
  nightly)
    channel="nightly"
    tag="$(resolve_nightly)"
    ;;
  go.mod)
    read -r required rpath rversion <<< "$(go_mod_pin)"
    [ "$required" != "-" ] || [ "$rpath" != "-" ] || fail "${NSGO_WORKING_DIRECTORY:-.}/go.mod does not require ${MODULE}"
    pinned="$required"
    if [ "$rpath" != "-" ]; then
      pinned="$rversion"
    fi
    if [ "$rpath" != "-" ] && [ "$rpath" != "$MODULE" ] || [ "$pinned" = "-" ] || [[ "$pinned" =~ $pseudo_re ]] || [[ ! "$pinned" =~ $exact_re ]]; then
      # No prebuilt release: a commit, a fork or a directory. The module's own nsgo is built, as go tool nsgo would build it, so nsgo runs without delegating.
      source="module"
      channel="module"
      if [ "$pinned" = "-" ]; then
        tag="directory"
      else
        tag="$pinned"
        module_cacheable="true"
      fi
    else
      tag="$pinned"
      case "$tag" in *-nightly.*) channel="nightly" ;; *) channel="stable" ;; esac
    fi
    ;;
  *)
    if [[ "$raw_version" =~ $exact_re ]]; then
      # Exact version: resolved without a network call.
      tag="v${raw_version#v}"
      case "$tag" in *-nightly.*) channel="nightly" ;; *) channel="stable" ;; esac
    elif [[ "$raw_version" =~ ^v?[0-9]+(\.[0-9]+)?$ ]]; then
      channel="stable"
      tag="$(resolve_partial "${raw_version#v}")"
    else
      fail "invalid version '${raw_version}': expected 'stable', 'nightly', 'go.mod', a partial version such as '0.6', or a release such as 'v0.6.0'"
    fi
    ;;
esac

# ---- 3. Install directory and cache key ----
tool_cache="${RUNNER_TOOL_CACHE:-${RUNNER_TEMP:-/tmp}}"
if [ "$source" = "module" ]; then
  command -v go > /dev/null 2>&1 ||
    fail "go.mod pins nsgo at ${tag}, which has no prebuilt release, so setup-nsgo builds it with Go: set up Go first (actions/setup-go)"
  if [ "$module_cacheable" = "true" ]; then
    # The binary depends on the pin, the versions go.sum resolves and the Go that compiles it.
    wd="${NSGO_WORKING_DIRECTORY:-.}"
    fingerprint="$(
      (
        cd "$wd" && go env GOVERSION
        for f in go.mod go.sum; do
          [ ! -f "$f" ] || cat "$f"
        done
      ) | sha256_of_stdin | cut -c1-16
    )"
    install_dir="${tool_cache}/nsgo/module-${fingerprint}/${platform}"
    cache_key="setup-nsgo-${platform}@${tag}@${fingerprint}"
  else
    # A directory's contents change without the version changing, so its build is not cached; Go's own build cache still serves it.
    install_dir="${RUNNER_TEMP:-/tmp}/setup-nsgo-module/${platform}"
    rm -rf "$install_dir"
    cache_key=""
  fi
  asset=""
else
  version="${tag#v}"
  asset="nsgo_${version}_${platform}.tar.gz"
  install_dir="${tool_cache}/nsgo/${tag}/${platform}"
  cache_key="setup-nsgo-${platform}@${tag}"
fi

local_hit="false"
[ ! -x "${install_dir}/nsgo" ] || local_hit="true"

if [ "$source" = "module" ]; then
  echo "Resolved NSGo ${tag}, built from the module (${platform})"
else
  echo "Resolved NSGo ${tag} (${channel}, ${platform})"
fi

emit_output "tag" "$tag"
emit_output "channel" "$channel"
emit_output "platform" "$platform"
emit_output "asset" "$asset"
emit_output "install-dir" "$install_dir"
emit_output "cache-key" "$cache_key"
emit_output "local-hit" "$local_hit"
emit_output "source" "$source"
