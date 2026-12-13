#!/usr/bin/env bash
# Minimal KDE config backup tool. Requires bash, jq, coreutils, tar;
# the gui subcommand additionally needs kdialog.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DB=${KDE_BACKUP_CATEGORIES:-$SCRIPT_DIR/categories.tsv}

CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
STATE_HOME=${XDG_STATE_HOME:-$HOME/.local/state}
DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
DEFAULT_BACKUP_DIR=$HOME/.config/kde-backup

WANT=
LABEL=

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "missing command: $1"; }

usage() {
  cat <<'EOF'
Usage:
  kde-backup.sh list
  kde-backup.sh backup   [-d DIR] [-l LABEL] [-c IDS]
  kde-backup.sh restore  [ARCHIVE] [-c IDS] [--to ROOT] [--no-snapshot]
  kde-backup.sh gui      # kdialog: category checklist, backup/restore

ARCHIVE defaults to a picker over ~/.config/kde-backup.
-c is a comma-separated category list, or "all" (default).
--to ROOT restores into ROOT/config, ROOT/state, ROOT/data instead of XDG dirs.
EOF
}

base_for() {
  case $1 in
    config) printf '%s' "$CONFIG_HOME" ;;
    state)  printf '%s' "$STATE_HOME" ;;
    data)   printf '%s' "$DATA_HOME" ;;
    *)      return 1 ;;
  esac
}

dest_for() {
  local p=$1 root=${2:-}
  if [[ -n $root ]]; then
    printf '%s/%s' "${root%/}" "$p"
  else
    case $p in
      config/*) printf '%s/%s' "$CONFIG_HOME" "${p#config/}" ;;
      state/*)  printf '%s/%s' "$STATE_HOME"  "${p#state/}" ;;
      data/*)   printf '%s/%s' "$DATA_HOME"   "${p#data/}" ;;
    esac
  fi
}

want_cat() {
  [[ -z $WANT || $WANT == all ]] && return 0
  local -a ids
  local id
  # Split on commas only: a plain ${WANT//,/ } would also glob against the cwd.
  IFS=, read -ra ids <<< "$WANT"
  for id in "${ids[@]}"; do
    [[ $id == "$1" ]] && return 0
  done
  return 1
}

acquire_lock() {
  local dir=$1 hash lock
  mkdir -p -- "$dir"
  command -v flock >/dev/null 2>&1 || return 0
  hash=$(printf '%s' "$dir" | sha256sum); hash=${hash%% *}
  lock=${TMPDIR:-/tmp}/.kde-backup-$hash.lock
  exec 9>"$lock"
  flock -n 9 || die "another backup is running for $dir"
}

# Pick an archive from the default backup dir: single file -> use it,
# multiple -> numbered picker (newest first), EOF -> use newest.
pick_default_archive() {
  local -a archives=()
  local line f i choice n
  while IFS= read -r line; do
    f=${line#* }
    archives+=("$f")
  done < <(find "$DEFAULT_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' \
           -printf '%T@ %p\n' 2>/dev/null | sort -rn)

  (( ${#archives[@]} > 0 )) || die "no backup in $DEFAULT_BACKUP_DIR; pass an archive path"
  if (( ${#archives[@]} == 1 )); then
    printf '%s' "${archives[0]}"
    return
  fi

  printf 'Select backup from %s (newest first):\n' "$DEFAULT_BACKUP_DIR" >&2
  i=1
  for f in "${archives[@]}"; do
    printf '  %d) %s\n' "$i" "${f##*/}" >&2
    i=$((i + 1))
  done
  choice=
  if read -r choice && [[ -n $choice ]]; then
    [[ $choice =~ ^[0-9]+$ ]] || die "invalid selection: $choice"
    n=10#$choice
    (( n >= 1 && n <= ${#archives[@]} )) || die "selection out of range: $choice"
    printf '%s' "${archives[n-1]}"
  else
    printf 'using newest: %s\n' "${archives[0]##*/}" >&2
    printf '%s' "${archives[0]}"
  fi
}

# TSV in: path<TAB>size<TAB>sha256<TAB>category
write_manifest() {
  local tsv=$1 out=$2 label=${3:-}
  jq -Rs --arg created "$(date -u +%FT%TZ)" --arg label "$label" '
    split("\n")
    | map(select(length > 0) | split("\t") |
        {path: .[0], size: (.[1] | tonumber), sha256: .[2], category: .[3]})
    | {version: 1, createdAt: $created, label: $label, files: .}
  ' < "$tsv" > "$out"
}

validate_manifest() {
  local mf=$1 p rel
  jq -e '.version == 1 and (.files | type == "array")' "$mf" >/dev/null 2>&1 \
    || die "invalid manifest: $mf"
  while IFS= read -r p; do
    [[ -z $p ]] && continue
    case $p in
      config/*|state/*|data/*) ;;
      *) die "unsafe archive path: $p" ;;
    esac
    rel=${p#*/}
    [[ -n $rel && $rel != /* && $rel != .. && $rel != ../* \
       && $rel != */../* && $rel != *//* ]] || die "unsafe archive path: $p"
  done < <(jq -r '.files[]? | .path // empty' "$mf")
}

extract_checked() {
  local archive=$1 out=$2
  mkdir -p -- "$out"
  if tar -tzf "$archive" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
    die "archive contains unsafe entry"
  fi
  tar -xzf "$archive" -C "$out" || die "cannot extract: $archive"
  [[ -f $out/manifest.json ]] || die "archive has no manifest.json"
  validate_manifest "$out/manifest.json"
}

cmd_list() {
  local id loc rel base
  local -a ids=()
  local -A total=() found=()
  while IFS=$'\t' read -r id loc rel _ || [[ -n $id ]]; do
    [[ -z $id || $id == \#* ]] && continue
    [[ -v total[$id] ]] || ids+=("$id")
    total[$id]=$(( ${total[$id]:-0} + 1 ))
    base=$(base_for "$loc") || continue
    [[ -e "$base/$rel" ]] && found[$id]=$(( ${found[$id]:-0} + 1 ))
  done < "$DB"

  printf '%-22s %8s  %s\n' CATEGORY 'PRESENT' PATHS_IN_DB
  for id in "${ids[@]}"; do
    printf '%-22s %3d/%-4d  %s paths\n' "$id" "${found[$id]:-0}" "${total[$id]}" "${total[$id]}"
  done
  printf '\nconfig=%s\nstate =%s\ndata  =%s\n' "$CONFIG_HOME" "$STATE_HOME" "$DATA_HOME"
}

cmd_backup() {
  local dest=$DEFAULT_BACKUP_DIR
  while (($#)); do
    case $1 in
      -d) (( $# >= 2 )) || die '-d needs a directory'; dest=$2; shift 2 ;;
      -l) (( $# >= 2 )) || die '-l needs a label'; LABEL=$2; shift 2 ;;
      -c) (( $# >= 2 )) || die '-c needs categories'; WANT=$2; shift 2 ;;
      *) die "unknown backup option: $1" ;;
    esac
  done

  acquire_lock "$dest"
  local work stage archive name
  work=$(mktemp -d)
  trap 'rm -rf "$work"' RETURN
  stage=$work/stage
  mkdir -p "$stage/config" "$stage/state" "$stage/data"
  : > "$work/files.tsv"

  local id loc rel base src f inner arch sha size n=0
  while IFS=$'\t' read -r id loc rel _ || [[ -n $id ]]; do
    [[ -z $id || $id == \#* ]] && continue
    want_cat "$id" || continue
    base=$(base_for "$loc") || die "bad location in $DB: $loc"
    src=$base/$rel
    [[ -e $src ]] || continue
    while IFS= read -r -d '' f; do
      [[ -f $f && ! -L $f ]] || continue
      inner=${f#"$base"/}
      arch=$loc/$inner
      mkdir -p "$stage/$(dirname -- "$arch")"
      cp -p -- "$f" "$stage/$arch"
      sha=$(sha256sum < "$f")
      sha=${sha%% *}
      size=$(stat -c %s -- "$f")
      printf '%s\t%s\t%s\t%s\n' "$arch" "$size" "$sha" "$id" >> "$work/files.tsv"
      n=$((n + 1))
    done < <(find "$src" -type f -print0 2>/dev/null)
  done < "$DB"

  (( n > 0 )) || die "no files found for selection"
  write_manifest "$work/files.tsv" "$stage/manifest.json" "$LABEL"

  name=kde-backup_$(date +%Y%m%d-%H%M%S).tar.gz
  archive=$dest/$name
  ( cd "$stage" && tar -czf "$archive" manifest.json config state data )
  printf 'backed up %d files -> %s\n' "$n" "$archive"
}

cmd_restore() {
  local archive=${1:-}
  if [[ -z $archive || $archive == -* ]]; then
    archive=$(pick_default_archive)
  else
    shift
  fi
  local root='' snapshot=1 cats=''
  while (($#)); do
    case $1 in
      -c|--categories) (( $# >= 2 )) || die '-c needs categories'; cats=$2; shift 2 ;;
      --to) (( $# >= 2 )) || die '--to needs a directory'; root=$2; shift 2 ;;
      --no-snapshot) snapshot=0; shift ;;
      *) die "unknown restore option: $1" ;;
    esac
  done
  [[ -f $archive ]] || die "no such archive: $archive"
  WANT=$cats

  local work ex snap snapdir name p catid dest sha size n=0
  work=$(mktemp -d)
  trap 'rm -rf "$work"' RETURN
  ex=$work/ex
  snap=$work/snap
  snapdir=$(dirname -- "$archive")
  mkdir -p "$snap"
  extract_checked "$archive" "$ex"
  jq -r '.files[]? | "\(.sha256)  \(.path)"' "$ex/manifest.json" > "$work/checks"
  ( cd "$ex" && sha256sum -c -- "$work/checks" >/dev/null ) \
    || die "payload does not match manifest"
  : > "$work/snap.tsv"

  local -a plan=()
  while IFS=$'\t' read -r p catid; do
    want_cat "$catid" || continue
    plan+=("$p")
    dest=$(dest_for "$p" "$root")
    if (( snapshot )) && [[ -f $dest ]]; then
      mkdir -p "$snap/$(dirname -- "$p")"
      cp -p -- "$dest" "$snap/$p"
      sha=$(sha256sum < "$dest"); sha=${sha%% *}
      size=$(stat -c %s -- "$dest")
      printf '%s\t%s\t%s\t%s\n' "$p" "$size" "$sha" "$catid" >> "$work/snap.tsv"
    fi
  done < <(jq -r '.files[]? | [.path, .category] | @tsv' "$ex/manifest.json")

  (( ${#plan[@]} > 0 )) || die "no files selected for restore"

  if [[ -s $work/snap.tsv ]]; then
    mkdir -p "$snap/config" "$snap/state" "$snap/data"
    write_manifest "$work/snap.tsv" "$snap/manifest.json" "pre-restore snapshot"
    name=pre-restore_$(date +%Y%m%d-%H%M%S).tar.gz
    ( cd "$snap" && tar -czf "$snapdir/$name" manifest.json config state data )
    printf 'pre-restore snapshot -> %s/%s\n' "$snapdir" "$name"
  fi

  for p in "${plan[@]}"; do
    [[ -f "$ex/$p" ]] || die "missing in archive: $p"
    dest=$(dest_for "$p" "$root")
    mkdir -p "$(dirname -- "$dest")"
    cp -p -- "$ex/$p" "$dest"
    case $p in
      config/kdeconnect/*) chmod 600 -- "$dest" ;;
    esac
    n=$((n + 1))
  done
  printf 'restored %d files\n' "$n"
}

gui_info()  { kdialog --title 'KDE Backup' --msgbox "$1" 2>/dev/null || true; }
gui_error() { kdialog --title 'KDE Backup' --error  "$1" 2>/dev/null || true; }

# kdialog --checklist prints one tag per line; -c wants a comma list.
gui_checklist() {
  local what=$1 text=$2 out line csv=
  shift 2
  out=$(kdialog --title "KDE Backup - $what" --separate-output --checklist "$text" "$@") \
    || return 1
  while IFS= read -r line; do
    [[ -n $line ]] && csv+=${csv:+,}$line
  done <<< "$out"
  printf '%s' "$csv"
}

gui_categories_db() {
  local -a rows=()
  local -A seen=()
  local id loc rel desc
  while IFS=$'\t' read -r id loc rel desc || [[ -n $id ]]; do
    [[ -z $id || $id == \#* ]] && continue
    [[ -v seen[$id] ]] && continue
    seen[$id]=1
    rows+=("$id" "${desc:-$id}" on)
  done < "$DB"
  gui_checklist categories 'Select categories to back up' "${rows[@]}"
}

gui_categories_archive() {
  local archive=$1 work
  work=$(mktemp -d)
  trap 'rm -rf "$work"' RETURN
  tar -xOzf "$archive" manifest.json > "$work/manifest.json"
  local -a rows=()
  local id count
  while IFS=$'\t' read -r id count; do
    rows+=("$id" "$count files" on)
  done < <(jq -r '.files | group_by(.category)[] |
           [.[0].category, (length | tostring)] | @tsv' "$work/manifest.json")
  gui_checklist restore 'Select categories to restore' "${rows[@]}"
}

cmd_gui() {
  command -v kdialog >/dev/null 2>&1 || die 'kdialog is not installed; use the CLI subcommands'
  local mode out ids label dest archive
  if ! mode=$(kdialog --title 'KDE Backup' --menu 'What do you want to do?' \
       backup Backup restore Restore); then return 0; fi

  case $mode in
    backup)
      if ! ids=$(gui_categories_db); then return 0; fi
      [[ -n $ids ]] || { gui_error 'No categories selected'; return 0; }
      if ! label=$(kdialog --title 'KDE Backup' --inputbox 'Backup label (optional)'); then return 0; fi
      if ! dest=$(kdialog --title 'KDE Backup' --getexistingdirectory "$DEFAULT_BACKUP_DIR"); then return 0; fi
      if out=$(cmd_backup -d "$dest" -l "$label" -c "$ids" 2>&1); then
        gui_info "$out"
      else
        gui_error "$out"
      fi
      ;;
    restore)
      if ! archive=$(kdialog --title 'KDE Backup' --getopenfilename "$DEFAULT_BACKUP_DIR" \
           '*.tar.gz|Backup archives'); then return 0; fi
      if ! ids=$(gui_categories_archive "$archive"); then return 0; fi
      [[ -n $ids ]] || { gui_error 'No categories selected'; return 0; }
      if out=$(cmd_restore "$archive" -c "$ids" 2>&1); then
        gui_info "$out"
      else
        gui_error "$out"
      fi
      ;;
  esac
}

for c in jq tar sha256sum find stat mktemp cp mkdir date grep sort dirname cat; do
  need "$c"
done
[[ -r $DB ]] || die "cannot read category database: $DB"

case ${1:-} in
  list)    shift; cmd_list "$@" ;;
  backup)  shift; cmd_backup "$@" ;;
  restore) shift; cmd_restore "$@" ;;
  gui)     shift; cmd_gui "$@" ;;
  -h|--help|help) usage ;;
  *) usage; exit 2 ;;
esac
