# Description: Homebrew package management and maintenance shortcuts.

_brew_command_brew_aliases() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "Error: Homebrew is not installed or not in PATH." >&2
    return 1
  fi
  brew "$@"
}

_brew_aliases_manage() {
  local action="${1:-help}"
  [ $# -eq 0 ] || shift
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    action=help
  fi
  case "$action" in
    help|-h|--help)
      echo "Usage: brew-manage <install|uninstall|search|info|list|upgrade|cleanup> [arguments...]"
      ;;
    install|uninstall|search|info)
      if [ $# -eq 0 ]; then
        echo "Usage: brew-manage $action <package_or_search> [arguments...]" >&2
        return 1
      fi
      _brew_command_brew_aliases "$action" "$@"
      ;;
    list) _brew_command_brew_aliases list "$@" ;;
    upgrade)
      _brew_command_brew_aliases update && _brew_command_brew_aliases upgrade "$@"
      ;;
    cleanup)
      _brew_command_brew_aliases cleanup "$@" || return $?
      if ! _brew_command_brew_aliases doctor; then
        echo "Warning: Homebrew doctor reported issues. Review the output above." >&2
      fi
      ;;
    *) echo "Error: Unknown Homebrew action: $action" >&2; return 1 ;;
  esac
}

alias brew-manage='_brew_aliases_manage' # Manage packages or run maintenance
alias brewup='_brew_aliases_manage cleanup' # Cleanup and doctor check
alias brewupg='_brew_aliases_manage upgrade' # Update and upgrade packages
alias brewi='_brew_aliases_manage install' # Install packages
alias brewu='_brew_aliases_manage uninstall' # Uninstall packages
alias brewls='_brew_aliases_manage list' # List installed packages
alias brewsrch='_brew_aliases_manage search' # Search packages
alias brewinfo='_brew_aliases_manage info' # Show package information
