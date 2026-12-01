#!/usr/bin/env bash

set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Skipping Alfred workflows (macOS is required)"
  exit 0
fi

alfred_app="${ALFRED_APP_PATH:-/Applications/Alfred 6.app}"
if [[ -z "${ALFRED_APP_PATH:-}" && ! -d "$alfred_app" ]]; then
  alfred_app='/Applications/Alfred 5.app'
fi
if [[ ! -d "$alfred_app" ]]; then
  echo "Skipping Alfred workflows (Alfred is not installed)"
  exit 0
fi

dotfiles_dir="${DOTFILES_DIR:-$HOME/dotfiles}"
workflows_dir="${ALFRED_PREFERENCES_DIR:-$HOME/Library/Application Support/Alfred/Alfred.alfredpreferences}/workflows"
mkdir -p "$workflows_dir"

link_workflow() {
  local name="$1" id="$2" source target plist
  source="$dotfiles_dir/alfred/$name"
  target="$workflows_dir/user.workflow.$id"
  if [[ ! -f "$source/info.plist" ]]; then
    echo "Alfred workflow source does not exist: $source" >&2
    return 1
  fi
  if [[ -L "$target" && "$source" -ef "$target" ]]; then
    echo "Alfred workflow is already linked: $name"
    return 0
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    echo "Alfred workflow already exists and was not changed: $target" >&2
    return 0
  fi
  for plist in "$workflows_dir"/*/info.plist; do
    [[ -f "$plist" ]] || continue
    if [[ "$(/usr/libexec/PlistBuddy -c 'Print :bundleid' "$plist" 2>/dev/null || true)" == "$id" ]]; then
      echo "Alfred workflow already imported and was not changed: $name"
      return 0
    fi
  done
  ln -s "$source" "$target"
  echo "Linked Alfred workflow: $name"
}

link_workflow restart-bluetooth com.dotfiles.restart-bluetooth
link_workflow clipboard-markdown local.enrique.clipboard-markdown
link_workflow markdown-linkedin local.enrique.markdown.linkedin
