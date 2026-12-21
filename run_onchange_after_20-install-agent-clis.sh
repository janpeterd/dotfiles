#!/bin/sh
set -eu

PATH="$HOME/.local/bin:$PATH"

review_and_install() {
  name=$1
  command_name=$2
  url=$3
  interpreter=$4

  if command -v "$command_name" >/dev/null 2>&1; then
    echo "$name is already installed"
    return 0
  fi

  if ! (: </dev/tty) 2>/dev/null; then
    echo "Cannot install $name without a terminal for source review and approval" >&2
    return 1
  fi

  installer=$(mktemp)
  if ! curl --fail --location --proto '=https' --tlsv1.2 --show-error "$url" -o "$installer"; then
    rm -f -- "$installer"
    return 1
  fi

  echo "Reviewing $name installer from $url"
  if command -v bat >/dev/null 2>&1; then
    bat --paging=always --style=plain -- "$installer" </dev/tty >/dev/tty
  else
    less -- "$installer" </dev/tty >/dev/tty
  fi

  printf 'Install %s? Type yes to execute the reviewed file: ' "$name" >/dev/tty
  IFS= read -r answer </dev/tty
  if [ "$answer" != "yes" ]; then
    echo "Skipped $name"
    rm -f -- "$installer"
    return 0
  fi

  "$interpreter" "$installer"
  rm -f -- "$installer"
}

review_and_install "Herdr app and core" hc "https://releases.herdr.dev/app/install.sh" sh
review_and_install "Herdr TUI" herdr "https://herdr.dev/install.sh" sh
review_and_install "OpenCode" opencode "https://opencode.ai/v2/install" bash
review_and_install "Claude Code" claude "https://claude.ai/install.sh" bash
