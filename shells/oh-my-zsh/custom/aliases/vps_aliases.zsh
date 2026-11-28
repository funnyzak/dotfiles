# Description: Aliases for Linux VPS benchmarking, auditing and quick diagnostics.

# Helper functions
# -----------------------------

_show_error_vps_aliases() {
  echo "Error: $1" >&2
  return 1
}

_show_usage_vps_aliases() {
  echo -e "$1"
  return 0
}

_require_command_vps_aliases() {
  if ! command -v "$1" >/dev/null 2>&1; then
    _show_error_vps_aliases "Required command not found: $1"
    return 1
  fi

  return 0
}

_require_linux_vps_aliases() {
  local alias_name="$1"

  if [ "$(uname -s)" != "Linux" ]; then
    _show_error_vps_aliases "$alias_name is intended for Linux VPS hosts."
    return 1
  fi

  return 0
}

_expand_home_vps_aliases() {
  local raw_value="$1"

  case "$raw_value" in
    "~")
      printf "%s\n" "$HOME"
      ;;
    "~/"*)
      printf "%s/%s\n" "$HOME" "${raw_value#"~/"}"
      ;;
    *)
      printf "%s\n" "$raw_value"
      ;;
  esac
}

_default_log_vps_aliases() {
  local tool_key="$1"
  printf "%s\n" "$HOME/vps-${tool_key}-$(date +%Y%m%d-%H%M%S).log"
}

_prepare_output_vps_aliases() {
  local output_target="$1"
  local store_root=""

  if [ -z "$output_target" ]; then
    return 0
  fi

  output_target="$(_expand_home_vps_aliases "$output_target")"
  store_root="$(dirname "$output_target")"

  if [ ! -d "$store_root" ]; then
    if ! mkdir -p "$store_root"; then
      _show_error_vps_aliases "Failed to create output directory: $store_root"
      return 1
    fi
  fi

  printf "%s\n" "$output_target"
}

_fetch_remote_script_vps_aliases() {
  local download_target="$1"
  local source_url=""

  shift

  if ! _require_command_vps_aliases curl; then
    return 1
  fi

  if [ -z "$download_target" ] || [ $# -eq 0 ]; then
    _show_error_vps_aliases "Remote script downloader received invalid arguments."
    return 1
  fi

  for source_url in "$@"; do
    echo "Trying source: $source_url"

    if curl -fsSL --connect-timeout 10 --max-time 180 "$source_url" -o "$download_target"; then
      if [ -s "$download_target" ]; then
        chmod +x "$download_target" 2>/dev/null
        echo "Downloaded script from: $source_url"
        return 0
      fi
    fi
  done

  rm -f "$download_target"
  _show_error_vps_aliases "Failed to download remote script from all configured sources."
  return 1
}

_run_command_with_output_vps_aliases() {
  local label_name="$1"
  local output_target="$2"
  local exit_code=0

  shift 2

  if [ -n "$output_target" ]; then
    output_target="$(_prepare_output_vps_aliases "$output_target")" || return 1

    (
      set -o pipefail
      "$@" 2>&1 | tee "$output_target"
    )
    exit_code=$?

    if [ $exit_code -eq 0 ]; then
      echo "Saved ${label_name} log to $output_target"
    fi
  else
    "$@"
    exit_code=$?
  fi

  if [ $exit_code -ne 0 ]; then
    _show_error_vps_aliases "${label_name} execution failed."
    return 1
  fi

  return 0
}

# Share download, execution and cleanup while keeping each tool's sources explicit.
_run_remote_vps_aliases() {
  local tool_name="$1" output_target="$2" use_privilege="$3"
  local script_cache exit_code
  local sources=() runner_args=(bash)
  shift 3
  case "$tool_name" in
    NodeQuality)
      sources=("https://run.NodeQuality.com" "https://raw.githubusercontent.com/LloydAsp/NodeQuality/main/NodeQuality.sh")
      ;;
    YABS)
      sources=("https://yabs.sh" "https://raw.githubusercontent.com/masonr/yet-another-bench-script/master/yabs.sh")
      ;;
    vps-audit)
      sources=("https://raw.githubusercontent.com/vernu/vps-audit/main/vps-audit.sh" "https://cdn.jsdelivr.net/gh/vernu/vps-audit@main/vps-audit.sh")
      ;;
    *) _show_error_vps_aliases "Unknown tool: $tool_name"; return 1 ;;
  esac
  if [[ "$use_privilege" == yes ]]; then
    _require_command_vps_aliases sudo || return 1
    runner_args=(sudo bash)
  fi
  script_cache=$(mktemp "${TMPDIR:-/tmp}/vps-script.XXXXXX") || return 1
  if ! _fetch_remote_script_vps_aliases "$script_cache" "${sources[@]}"; then
    rm -f "$script_cache"
    return 1
  fi
  _run_command_with_output_vps_aliases "$tool_name" "$output_target" "${runner_args[@]}" "$script_cache" "$@"
  exit_code=$?
  rm -f "$script_cache"
  return "$exit_code"
}

_run_nodequality_vps_aliases() {
  local output_target="$1"
  shift
  _run_remote_vps_aliases NodeQuality "$output_target" no "$@"
}

_run_yabs_vps_aliases() {
  local output_target="$1"
  shift
  _run_remote_vps_aliases YABS "$output_target" no "$@"
}

_run_audit_vps_aliases() {
  local output_target="$1" use_privilege="$2"
  shift 2
  _run_remote_vps_aliases vps-audit "$output_target" "$use_privilege" "$@"
}

# VPS benchmarking
# -----------------------------

_vps_aliases_vps_benchmark() {
  _show_usage_vps_aliases "Run the NodeQuality benchmark on a Linux VPS.\nUsage:\n  vps-benchmark [--output path] [nodequality_args]\nExamples:\n  vps-benchmark\n  vps-benchmark --output ~/bench.log -E\n  vps-benchmark -- -4 -d /root"

  local output_target=""
  local upstream_args=()

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if ! _require_linux_vps_aliases "vps-benchmark"; then
    return 1
  fi

  while [ $# -gt 0 ]; do
    case "$1" in
      -o|--output)
        if [ -z "$2" ]; then
          _show_error_vps_aliases "Missing value for --output."
          return 1
        fi
        output_target="$2"
        shift 2
        ;;
      --help)
        return 0
        ;;
      --)
        shift
        while [ $# -gt 0 ]; do
          upstream_args+=("$1")
          shift
        done
        ;;
      *)
        upstream_args+=("$1")
        shift
        ;;
    esac
  done

  echo "Running NodeQuality benchmark..."
  _run_nodequality_vps_aliases "$output_target" "${upstream_args[@]}"
}

alias vps-benchmark='_vps_aliases_vps_benchmark' # Run NodeQuality benchmark with optional log capture

_vps_aliases_vps_benchmark_save() {
  _show_usage_vps_aliases "Run NodeQuality and save the console log.\nUsage:\n  vps-benchmark-save [output_path:$HOME/vps-nodequality-<timestamp>.log] [nodequality_args]\nExamples:\n  vps-benchmark-save\n  vps-benchmark-save ~/nodequality.log -E\n  vps-benchmark-save -4"

  local output_target=""

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if ! _require_linux_vps_aliases "vps-benchmark-save"; then
    return 1
  fi

  while [ $# -gt 0 ]; do
    case "$1" in
      -o|--output)
        if [ -z "$2" ]; then
          _show_error_vps_aliases "Missing value for --output."
          return 1
        fi
        output_target="$2"
        shift 2
        ;;
      --)
        shift
        break
        ;;
      *)
        if [ "${1#-}" = "$1" ] && [ -z "$output_target" ]; then
          output_target="$1"
          shift
        fi
        break
        ;;
    esac
  done

  if [ -z "$output_target" ]; then
    output_target="$(_default_log_vps_aliases "nodequality")"
  fi

  echo "Running NodeQuality benchmark and saving the console log..."
  _run_nodequality_vps_aliases "$output_target" "$@"
}

alias vps-benchmark-save='_vps_aliases_vps_benchmark_save' # Run NodeQuality and save the console log

_vps_aliases_vps_yabs() {
  _show_usage_vps_aliases "Run YABS for CPU, disk and network benchmarking.\nUsage:\n  vps-yabs [--output path] [yabs_args]\nExamples:\n  vps-yabs\n  vps-yabs -r\n  vps-yabs --output ~/yabs.log -- -f -i"

  local output_target=""
  local upstream_args=()

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if ! _require_linux_vps_aliases "vps-yabs"; then
    return 1
  fi

  while [ $# -gt 0 ]; do
    case "$1" in
      -o|--output)
        if [ -z "$2" ]; then
          _show_error_vps_aliases "Missing value for --output."
          return 1
        fi
        output_target="$2"
        shift 2
        ;;
      --help)
        return 0
        ;;
      --)
        shift
        while [ $# -gt 0 ]; do
          upstream_args+=("$1")
          shift
        done
        ;;
      *)
        upstream_args+=("$1")
        shift
        ;;
    esac
  done

  echo "Running YABS benchmark..."
  _run_yabs_vps_aliases "$output_target" "${upstream_args[@]}"
}

alias vps-yabs='_vps_aliases_vps_yabs' # Run YABS with optional log capture

# VPS auditing and diagnostics
# -----------------------------

_vps_aliases_vps_install_ossutil() {
  _show_usage_vps_aliases "Install Alibaba Cloud ossutil on a Linux VPS.\nUsage:\n  vps-install-ossutil"

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if [ $# -gt 0 ]; then
    _show_error_vps_aliases "Unknown parameter: $1"
    return 1
  fi

  if ! _require_linux_vps_aliases "vps-install-ossutil" ||
    ! _require_command_vps_aliases curl ||
    ! _require_command_vps_aliases sudo; then
    return 1
  fi

  if ! sudo -v; then
    _show_error_vps_aliases "Failed to acquire sudo privileges."
    return 1
  fi

  echo "Installing Alibaba Cloud ossutil..."
  if ! (
    set -o pipefail
    curl -fsSL https://gosspublic.alicdn.com/ossutil/install.sh | sudo bash
  ); then
    _show_error_vps_aliases "Failed to install Alibaba Cloud ossutil."
    return 1
  fi

  return 0
}

alias vps-install-ossutil='_vps_aliases_vps_install_ossutil' # Install Alibaba Cloud ossutil

_vps_aliases_vps_audit() {
  _show_usage_vps_aliases "Run the vps-audit security and health checks.\nUsage:\n  vps-audit [--output path] [--no-sudo]\nExamples:\n  vps-audit\n  vps-audit --output ~/vps-audit.log\n  vps-audit --no-sudo"

  local output_target=""
  local use_privilege="auto"
  local upstream_args=()

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if ! _require_linux_vps_aliases "vps-audit"; then
    return 1
  fi

  while [ $# -gt 0 ]; do
    case "$1" in
      -o|--output)
        if [ -z "$2" ]; then
          _show_error_vps_aliases "Missing value for --output."
          return 1
        fi
        output_target="$2"
        shift 2
        ;;
      --no-sudo)
        use_privilege="no"
        shift
        ;;
      --help)
        return 0
        ;;
      --)
        shift
        while [ $# -gt 0 ]; do
          upstream_args+=("$1")
          shift
        done
        ;;
      *)
        upstream_args+=("$1")
        shift
        ;;
    esac
  done

  if [ "$use_privilege" = "auto" ]; then
    if [ "$(id -u)" -eq 0 ]; then
      use_privilege="no"
    else
      use_privilege="yes"
    fi
  fi

  echo "Running VPS audit..."
  _run_audit_vps_aliases "$output_target" "$use_privilege" "${upstream_args[@]}"
}

alias vps-audit='_vps_aliases_vps_audit' # Run vps-audit with safer download and optional log capture

_vps_aliases_vps_quick_info() {
  _show_usage_vps_aliases "Show a quick local Linux VPS overview.\nUsage:\n  vps-quick-info"

  local host_name=""
  local os_name="unknown"
  local kernel_name=""

  if [ "$1" = "--help" ]; then
    return 0
  fi

  if ! _require_linux_vps_aliases "vps-quick-info"; then
    return 1
  fi

  host_name="$(hostname 2>/dev/null || echo "unknown")"
  kernel_name="$(uname -r 2>/dev/null || echo "unknown")"

  if [ -r "/etc/os-release" ]; then
    os_name="$(awk -F= "/^PRETTY_NAME=/{gsub(/\\\"/, \"\", \$2); print \$2}" /etc/os-release)"
  fi

  echo "Hostname: $host_name"
  echo "Operating System: $os_name"
  echo "Kernel: $kernel_name"
  echo "Uptime:"
  uptime 2>/dev/null || true
  echo ""
  echo "CPU:"
  if command -v lscpu >/dev/null 2>&1; then
    LC_ALL=C lscpu | grep -E "^Architecture|^CPU\\(s\\)|^Model name|^Thread|^Core|^Socket"
  else
    uname -m
  fi
  echo ""
  echo "Memory:"
  if command -v free >/dev/null 2>&1; then
    free -h
  else
    grep -E "MemTotal|MemAvailable|SwapTotal|SwapFree" /proc/meminfo 2>/dev/null || true
  fi
  echo ""
  echo "Disk:"
  df -h /
}

alias vps-quick-info='_vps_aliases_vps_quick_info' # Show a quick local Linux VPS overview

# Help
# -----------------------------

_vps_aliases_vps_help() {
  _show_usage_vps_aliases "VPS aliases overview.\nUsage:\n  vps-help\n\nAvailable commands:\n  vps-benchmark       Run NodeQuality for IP, route and mixed VPS quality checks\n  vps-benchmark-save  Run NodeQuality and save the console log to a local file\n  vps-yabs            Run YABS for CPU, disk and network benchmarking\n  vps-install-ossutil Install Alibaba Cloud ossutil\n  vps-audit           Run a safer vps-audit wrapper with download fallback support\n  vps-quick-info      Show a quick local Linux VPS summary\n  vps-help            Show this help message\n\nNotes:\n  NodeQuality: best for route, IP and mixed VPS quality checks\n  YABS: better fallback for common CPU, disk and network benchmarks\n  vps-audit: targeted at Linux servers, especially Debian and Ubuntu\n  Use --help for wrapper help, or pass upstream flags directly when supported."
}

alias vps-help='_vps_aliases_vps_help' # Display help for VPS aliases
