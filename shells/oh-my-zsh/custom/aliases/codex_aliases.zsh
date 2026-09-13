# Description: Codex command shortcuts.

_codex_aliases_help() {
  echo "Usage: codex-free [args...] - Codex bypass approval and sandbox"
}

alias codex-free='codex --dangerously-bypass-approvals-and-sandbox' # Run Codex with approval and sandbox bypass
alias codex-help='_codex_aliases_help' # Display shortcuts
