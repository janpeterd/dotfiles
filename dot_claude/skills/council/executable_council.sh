#!/usr/bin/env bash
# Run the external council delegates headless and in parallel, read-only.
# Usage: council.sh <prompt-file> [out-dir]
# Members come from COUNCIL_MEMBERS (space-separated <cli>:<model>), default below.
# COUNCIL_FILES (space-separated paths) attaches images or files to every delegate.
# Each delegate's final answer lands in <out-dir>/<label>.md, its log in <label>.log.
set -uo pipefail

prompt_file=${1:?usage: council.sh <prompt-file> [out-dir]}
out_dir=${2:-$(mktemp -d "${TMPDIR:-/tmp}/council.XXXXXX")}
members=${COUNCIL_MEMBERS:-"codex:gpt-5.6-terra opencode:opencode/glm-5.3-flash-free opencode:opencode/deepseek-v4.1-flash-free"}
limit=${COUNCIL_TIMEOUT:-1500}
mkdir -p "$out_dir"
prompt=$(<"$prompt_file")
codex_files=() opencode_files=()
for f in ${COUNCIL_FILES:-}; do
  codex_files+=(-i "$f")
  opencode_files+=(-f "$f")
done

run_member() {
  local cli=$1 model=$2 label
  label=$(printf '%s' "${model##*/}" | tr -c 'A-Za-z0-9.-' '_')
  case "$cli" in
    codex)
      timeout "$limit" codex exec -m "$model" -c model_reasoning_effort=high \
        -s read-only --skip-git-repo-check --ephemeral \
        -o "$out_dir/$label.md" "${codex_files[@]}" -- "$prompt" >"$out_dir/$label.log" 2>&1 ;;
    opencode)
      timeout "$limit" opencode run --agent plan -m "$model" --archived "${opencode_files[@]}" -- "$prompt" \
        >"$out_dir/$label.log" 2>&1
      sed -E 's/\x1b\[[0-9;]*m//g' "$out_dir/$label.log" >"$out_dir/$label.md" ;;
    *) echo "unknown cli: $cli" >"$out_dir/$label.log"; return 2 ;;
  esac
  local rc=$?
  echo "$label exit=$rc" >>"$out_dir/status"
}

: >"$out_dir/status"
for m in $members; do
  run_member "${m%%:*}" "${m#*:}" &
done
wait
echo "council out: $out_dir"
cat "$out_dir/status"
