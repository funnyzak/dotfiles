# Description: macOS system management and software installation

_mac_aliases_install_packages() {
  local mode="$1" package result=0
  local -a check_command install_command
  shift
  case "$mode" in
    cask) check_command=(brew list --cask); install_command=(brew install --cask) ;;
    formula) check_command=(brew list --formula); install_command=(brew install) ;;
    npm) check_command=(npm list -g); install_command=(npm install -g) ;;
    pip) check_command=(pip3 show); install_command=(pip3 install) ;;
    *) printf 'Unknown package mode: %s\n' "$mode" >&2; return 2 ;;
  esac
  for package in "$@"; do
    if "${check_command[@]}" "$package" >/dev/null 2>&1; then
      continue
    fi
    printf 'Installing %s...\n' "$package"
    "${install_command[@]}" "$package" || {
      result=$?
      printf 'Failed to install %s. Continuing with next package...\n' "$package" >&2
    }
  done
  return "$result"
}

_mac_aliases_install_essential() {
  if ! command -v brew >/dev/null 2>&1; then
    local installer
    printf '%s\n' 'Installing Homebrew...'
    installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh) || return
    /bin/bash -c "$installer" || return
    command -v brew >/dev/null 2>&1 || {
      printf '%s\n' 'Homebrew is not in PATH. Follow its shell setup instructions, then retry.' >&2
      return 127
    }
  fi

  local casks=("hiddenbar" "devtoys" "textmate" "ipatool" "flipper" "libreoffice" "pdfsam-basic" "studio-3t" "imagej" "vlc" "oss-browser" "postman" "raycast" "dotnet-sdk")
  local formulae=("whois" "apprise" "ansible" "pipx" "rclone" "watch" "caddy" "wget" "git" "cocoapods" "pyenv" "ffmpeg" "imagemagick" "tree" "findutils" "minio/stable/mc" "maven" "docker" "lazydocker" "htop" "btop" "yt-dlp" "fd" "ghostscript" "golang" "rust" "goreleaser" "serve" "autojump" "jq" "gh" "frpc" "nvm" "pandoc" "openjdk@11" "openjdk@17")
  local result=0
  _mac_aliases_install_packages cask "${casks[@]}" || result=$?
  _mac_aliases_install_packages formula "${formulae[@]}" || result=$?
  return "$result"
}
alias mac-install-essential='_mac_aliases_install_essential' # Install essential macOS software via Homebrew

_mac_aliases_install_node() {
  if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
    brew install node || return
  fi
  local npm_packages=("pushoo-cli" "pake" "fpdf2pic" "picgo" "prettier" "rimraf" "npm-check-updates" "eslint" "typescript" "@vscode/vsce" "@githubnext/github-copilot-cli")
  _mac_aliases_install_packages npm "${npm_packages[@]}"
}
alias mac-install-node='_mac_aliases_install_node' # Install Node.js and npm packages

_mac_aliases_install_python() {
  if ! command -v pip3 >/dev/null 2>&1; then
    brew install python3 || return
  fi
  local result=0
  if ! command -v uv >/dev/null 2>&1; then
    brew install uv || result=$?
  fi
  local pip_packages=("ansible")
  _mac_aliases_install_packages pip "${pip_packages[@]}" || result=$?
  return "$result"
}
alias mac-install-python='_mac_aliases_install_python' # Install Python packages

_mac_aliases_setup_all() {
  local installer result=0
  for installer in _mac_aliases_install_essential _mac_aliases_install_node _mac_aliases_install_python; do
    "$installer" || result=$?
  done
  if [[ $result -ne 0 ]]; then
    printf '%s\n' 'Some installations had errors. Please check the output above.' >&2
    return "$result"
  fi
  printf '%s\n' 'All software has been successfully installed.'
}
alias mac-setup-all='_mac_aliases_setup_all' # Setup all essential software and packages

_mac_aliases_brew_update() {
  brew update && brew upgrade && brew cleanup
}
alias mac-brew-update='_mac_aliases_brew_update' # Update, upgrade and clean Homebrew packages
alias mac-brew-doctor='brew doctor' # Run Homebrew diagnostics

_mac_aliases_brew_list() {
  case "${1:-}" in
    --casks) shift; brew list --cask "$@" ;;
    --formulae) shift; brew list --formula "$@" ;;
    '') brew list --cask && brew list --formula ;;
    -h|--help) printf '%s\n' 'Usage: mac-brew-list [--casks|--formulae] [brew list options]' ;;
    *) printf '%s\n' 'Usage: mac-brew-list [--casks|--formulae] [brew list options]' >&2; return 2 ;;
  esac
}
alias mac-brew-list='_mac_aliases_brew_list' # List installed casks and formulae

_mac_aliases_flush_dns() {
  sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder
}
alias mac-flush-dns='_mac_aliases_flush_dns' # Flush DNS cache on macOS
alias mac-purge-memory='sudo purge' # Purge inactive memory on macOS

_mac_aliases_info() {
  echo "macOS Version:"
  sw_vers

  echo -e "\nHardware Information:"
  system_profiler SPHardwareDataType | grep -E "Model Name|Processor|Memory|Serial"

  echo -e "\nDisk Usage:"
  df -h | grep -E "Size|disk1|disk2"

  echo -e "\nMemory Usage:"
  vm_stat | perl -ne "/page size of (\d+)/ and \$size=\$1; /Pages free: (\d+)/ and printf(\"Free Memory: %.2f GB\n\", \$1 * \$size / 1048576 / 1024); /Pages active: (\d+)/ and printf(\"Active Memory: %.2f GB\n\", \$1 * \$size / 1048576 / 1024); /Pages inactive: (\d+)/ and printf(\"Inactive Memory: %.2f GB\n\", \$1 * \$size / 1048576 / 1024);"

  echo -e "\nIP Addresses:"
  ifconfig | grep inet | grep -v inet6 | grep -v 127.0.0.1 | awk "{print \$2}"
}
alias mac-info='_mac_aliases_info' # Display macOS system information

_mac_aliases_help() {
  cat <<'EOF'
mac-install-essential   - Install essential macOS software via Homebrew
mac-install-node        - Install Node.js and npm packages
mac-install-python      - Install Python packages
mac-setup-all           - Setup all essential software and packages
mac-brew-update         - Update all Homebrew packages
mac-brew-doctor         - Run Homebrew diagnostics
mac-brew-list           - List all installed Homebrew packages
mac-flush-dns           - Flush DNS cache on macOS
mac-purge-memory        - Purge inactive memory on macOS
mac-info                - Display macOS system information
mac-help                - Show this help message
EOF
}
alias mac-help='_mac_aliases_help' # Show macOS aliases help
