#!/usr/bin/env bash
# Get Samsung's speaker and webcam tuning out of YOUR OWN laptop's Windows files.
# Nothing is downloaded and nothing is written to the source.
set -euo pipefail

usage() {
  cat <<'U'
usage: extract.sh [--from SOURCE] [--out DIR]

SOURCE is one of
  a partition      /dev/nvme0n1pN, mounted read-only for the duration (needs root)
  install.wim      (or .esd/.swm) from the recovery partition
  a directory      a mounted Windows (or recovery) partition, or a FileRepository copy
Without --from, Samsung's recovery partition is looked up by its label (SAMSUNG_REC2).

Needs wimlib-imagex (package: wimlib or wimtools) unless SOURCE is a directory
that already holds the driver folders. DIR defaults to ./out.
U
}

from='' out=out
while [ $# -gt 0 ]; do
  case $1 in
    --from) from=${2:?}; shift 2 ;;
    --out) out=${2:?}; shift 2 ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
die() { echo "extract.sh: $*" >&2; exit 1; }

tmp=$(mktemp -d)
mnt=
cleanup() {
  if [ -n "$mnt" ]; then umount "$mnt" && rmdir "$mnt"; fi
  rm -rf "$tmp"
}
trap cleanup EXIT

if [ -z "$from" ]; then
  from=$(readlink -f /dev/disk/by-label/SAMSUNG_REC2 2>/dev/null) && [ -b "$from" ] \
    || die "no partition labelled SAMSUNG_REC2; pass --from (see --help)"
  echo "recovery partition: $from"
fi

if [ -b "$from" ]; then
  [ "$(id -u)" = 0 ] || die "$from is a partition: run as root, or mount it yourself read-only and pass the directory"
  mnt=$(mktemp -d)
  mount -o ro "$from" "$mnt" || { rmdir "$mnt"; mnt=; die "cannot mount $from (BitLocker? then use the recovery partition)"; }
  from=$mnt
fi

# The driver folders we want, by name; the hash at the end differs per release.
want='/(maximextension|intcoed_oemlibpath)\.inf_|\.(aiqb|cpf)$|/graph_settings_[^/]*\.xml$'
repo='Windows/System32/DriverStore/FileRepository'

if [ -d "$from" ]; then
  dir=$from
  if [ -d "$from/$repo" ]; then dir=$from/$repo; fi
  # No drivers here: a recovery partition, which holds the factory image instead.
  if ! find "$dir" -path '*.inf_*' -print -quit 2>/dev/null | grep -q .; then
    wim=$(find "$from" -iname 'install.wim' -o -iname 'install.esd' -o -iname 'install.swm' 2>/dev/null | head -n 1)
    [ -n "$wim" ] || die "neither Windows drivers nor an install.wim under $from"
    from=$wim
  else
    find "$dir" -type f | grep -iE "$want" > "$tmp/files" || die "no Samsung tuning files under $dir"
    while read -r f; do
      d=$tmp/x/$(basename "$(dirname "$f")")
      mkdir -p "$d"
      cp "$f" "$d/"
    done < "$tmp/files"
  fi
fi

if [ -f "$from" ]; then
  command -v wimlib-imagex > /dev/null || die "wimlib-imagex not found (package wimlib or wimtools)"
  echo "factory image: $from"
  ref=()
  case ${from,,} in *.swm) ref=(--ref="${from%.*}*.swm") ;; esac
  n=$(wimlib-imagex info "$from" | sed -n 's/^Image Count: *//p')
  for i in $(seq "$n"); do
    wimlib-imagex dir "$from" "$i" "${ref[@]}" --path="/$repo" 2> /dev/null | grep -iE "$want" > "$tmp/files" && break
  done
  [ -s "$tmp/files" ] || die "no Samsung tuning files in any of the $n images"
  # Folders among the matches would be extracted twice: files only.
  grep -E '\.[A-Za-z]+$' "$tmp/files" | grep -vE '\.inf_[^/]*$' > "$tmp/list"
  mkdir -p "$tmp/x"
  wimlib-imagex extract "$from" "$i" "${ref[@]}" "@$tmp/list" --dest-dir="$tmp/x" --no-acls --preserve-dir-structure > /dev/null
fi

mkdir -p "$out/speakers" "$out/webcam"
get() { # get DIR PATTERN...: copy the matches there
  local d=$1 p
  shift
  for p; do find "$tmp/x" -type f -iname "$p" -exec cp -f {} "$d/" \;; done
}
get "$out/speakers" MaximExtension.inf 'dsm_*_lib.bin'
get "$out/webcam" '*.aiqb' '*.cpf' 'graph_settings_*.xml'
chmod -R u+rwX,go+rX "$out"
if [ -n "${SUDO_UID-}" ]; then chown -R "$SUDO_UID:${SUDO_GID-$SUDO_UID}" "$out"; fi

echo
echo "in $out:"
(cd "$out" && find . -type f -exec sha256sum {} + | sort -k 2 | tee SHA256SUMS | sed 's/^\(.\{12\}\)[0-9a-f]*  /  \1…  /')

inf=$out/speakers/MaximExtension.inf
if [ -f "$inf" ]; then
  models=$(tr -d '\0' < "$inf" | LC_ALL=C grep -aoE '^\[IntcAzAudModel_[0-9A-Fa-f]{8}_AddReg\]' | sed 's/.*Model_\(.*\)_AddReg.*/\1/' | sort -u)
  mine=$(sed -n 's/^Subsystem Id: 0x//p' /proc/asound/card*/codec#* 2> /dev/null | grep -i '^144d' | head -n 1 | tr a-f A-F)
  echo
  echo "speaker models in the INF: $(echo $models)"
  if [ -n "$mine" ]; then
    if echo "$models" | grep -qix "$mine"; then echo "this laptop: $mine (included)"; else echo "this laptop: $mine (NOT in the INF)"; fi
  fi
fi
