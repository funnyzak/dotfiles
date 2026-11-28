# Description: Claude Code and OpenCode command shortcuts.

_claudecode_aliases_free() {
  IS_SANDBOX=1 claude --dangerously-skip-permissions "$@"
}

_claudecode_aliases_router_free() {
  IS_SANDBOX=1 ccr code --permission-mode bypassPermissions "$@"
}

_claudecode_aliases_help() {
  printf '%s\n' 'Claude Code shortcuts:' \
    '  oc / ocr [args...] - OpenCode / OpenCode run' \
    '  cc-free [args...] - Claude Code bypass permission' \
    '  ccr-free [args...] - Claude Code Router bypass permission' \
    '  cc-usage [args...] - Show usage via ccusage' \
    '  cc-monitor [args...] - Run Claude Monitor'
}

alias oc='opencode' # Run OpenCode
alias ocr='opencode run' # Run an OpenCode prompt
alias cc-free='_claudecode_aliases_free' # Run Claude Code with permission bypass
alias ccr-free='_claudecode_aliases_router_free' # Run Claude Code Router with permission bypass
alias cc-usage='npx ccusage' # Show Claude Code usage
alias cc-monitor='claude-monitor' # Run Claude Monitor
alias cc-help='_claudecode_aliases_help' # Display shortcuts
