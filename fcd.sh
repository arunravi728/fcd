#!/usr/bin/env bash

# fcd - Fuzzy Directory Changer using fzf
#
# Usage:
#   1. Source this script in your shell configuration (~/.zshrc or ~/.bashrc)
#
#   2. Use the command:
#      fcd [start_dir] [query_args...]
#
# Examples:
#   fcd                  - Fuzzy search subdirectories of current directory
#   fcd my project       - Search recursively for "my project" from current directory
#   fcd /usr local bin   - Start search from /usr and search for "local bin"
#   fcd ~/Documents      - Directly cd to ~/Documents (since it exists)

# Core search and selection logic
_fcd_find_and_select() {
  local target="$*"
  
  # 1. Direct match check
  if [ -d "$target" ]; then
    echo "$target"
    return 0
  fi

  # 2. Dynamic start directory extraction
  local start_dir="."
  if [ -d "$1" ]; then
    start_dir="$1"
    shift
    target="$*"
  fi

  # 3. Choose the fastest search engine available
  local search_cmd
  if command -v fd >/dev/null 2>&1; then
    # Use fd (fast, multithreaded, respects .gitignore)
    search_cmd="fd --type d --hidden --follow --exclude .git --exclude node_modules --exclude Library --exclude System . \"$start_dir\""
  else
    # Fall back to highly-optimized find
    search_cmd="find \"$start_dir\" -mindepth 1 \
      \( -name '.git' \
      -o -name 'node_modules' \
      -o -name 'bower_components' \
      -o -name 'Library' \
      -o -name 'System' \
      -o -name 'Caches' \
      -o -name '.venv' \
      -o -name 'venv' \) -prune \
      -o -type d -print"
  fi

  # 4. Run search and feed to a beautifully configured fzf instance
  local selected_dir
  selected_dir=$(eval "$search_cmd" 2>/dev/null | fzf \
    -q "$target" \
    -1 -0 \
    --height 40% \
    --layout=reverse \
    --border=rounded \
    --prompt=" fcd > " \
    --info=inline \
    --color="border:#58a6ff,prompt:#58a6ff,pointer:#ff7b72")

  if [ -n "$selected_dir" ]; then
    echo "$selected_dir"
    return 0
  fi

  return 1
}

# 5. Determine if sourced or executed directly
if [ -n "$ZSH_VERSION" ]; then
  [[ "$ZSH_EVAL_CONTEXT" =~ :file$ ]] && sourced=1 || sourced=0
elif [ -n "$BASH_VERSION" ]; then
  [[ "$BASH_SOURCE" != "$0" ]] && sourced=1 || sourced=0
else
  (return 2>/dev/null) && sourced=1 || sourced=0
fi

# 6. Define function or run directly
if [ "$sourced" -eq 1 ]; then
  fcd() {
    local dir
    dir=$(_fcd_find_and_select "$@")
    [ -n "$dir" ] && cd "$dir"
  }
else
  dir=$(_fcd_find_and_select "$@")
  if [ -n "$dir" ]; then
    echo "$dir"
  else
    exit 1
  fi
fi
