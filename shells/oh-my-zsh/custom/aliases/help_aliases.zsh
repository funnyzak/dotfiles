# Description: Command cheatsheets, alias discovery, and terminal reload helpers.

_help_aliases_cheatsheet() (
  local source_mode="$1" script_path remote_url
  shift
  local branch_name="${REPO_BRANCH:-main}"
  local urls=("https://raw.githubusercontent.com/funnyzak/cli-cheatsheets/refs/heads/$branch_name/cheatsheet.sh")
  if [ "$source_mode" = auto ]; then
    urls=("https://gitee.com/funnyzak/cli-cheatsheets/raw/$branch_name/cheatsheet.sh" "${urls[@]}")
  fi
  script_path=$(mktemp) || return
  trap 'rm -f -- "$script_path"' EXIT
  for remote_url in "${urls[@]}"; do
    if curl -fsSL --connect-timeout 5 --max-time 30 "$remote_url" -o "$script_path"; then
      chmod +x "$script_path" && "$script_path" "$@"
      return $?
    fi
  done
  echo "Error: Unable to download the command cheatsheet." >&2
  return 1
)

alias cs='_help_aliases_cheatsheet auto' # Show a command cheatsheet, with a fallback download source
alias cs2='_help_aliases_cheatsheet github' # Show a command cheatsheet from GitHub

_help_aliases_help() {
  local aliases_dir="${ZSH_CUSTOM:-${ZSH:-$HOME/.oh-my-zsh}/custom}/aliases"
  local category_filter="" verbose=false alias_file category_name description
  while [ $# -gt 0 ]; do
    case "$1" in
      -h|--help) echo "Usage: aliases-help [-v] [category]"; return 0 ;;
      -v) verbose=true ;;
      -*) echo "Error: Unknown option: $1" >&2; return 1 ;;
      *)
        [ -z "$category_filter" ] || { echo "Error: Expected one category filter." >&2; return 1; }
        category_filter="$1"
        ;;
    esac
    shift
  done
  [ -d "$aliases_dir" ] || { echo "Error: Alias directory not found: $aliases_dir" >&2; return 1; }
  [ -z "${ZSH_VERSION:-}" ] || setopt localoptions nullglob
  for alias_file in "$aliases_dir"/*_aliases.zsh; do
    [ -r "$alias_file" ] || continue
    category_name="${alias_file##*/}"
    category_name="${category_name%_aliases.zsh}"
    [[ "$category_name" == *"$category_filter"* ]] || continue
    description=$(sed -n 's/^# Description: *//p' "$alias_file" | head -n 1)
    printf '%-20s %s\n' "$category_name" "${description:-No description available}"
    if "$verbose"; then
      printf '  %s\n' "$alias_file"
    fi
    if [ -n "$category_filter" ]; then
      awk '/^alias [^=[:space:]]+=/ { name=$0; sub(/^alias /,"",name); sub(/=.*/,"",name); print "  " name }' "$alias_file"
    fi
  done
  return 0
}

alias aliases-help='_help_aliases_help' # List categories, or show commands in matching categories

_help_aliases_reload() {
  local aliases_dir="${ZSH_CUSTOM:-${ZSH:-$HOME/.oh-my-zsh}/custom}/aliases"
  local category_name alias_file loaded_count=0
  local alias_files=()
  if [ "${1:-}" = --help ] || [ "${1:-}" = -h ]; then
    echo "Usage: aliases-reload [category ...]"
    return 0
  fi
  [ -d "$aliases_dir" ] || { echo "Error: Alias directory not found: $aliases_dir" >&2; return 1; }
  [ -z "${ZSH_VERSION:-}" ] || setopt localoptions nullglob
  if [ $# -eq 0 ]; then
    alias_files=("$aliases_dir"/*_aliases.zsh)
  else
    for category_name in "$@"; do
      case "$category_name" in
        ''|*[!a-zA-Z0-9_-]*) echo "Error: Invalid alias category: $category_name" >&2; return 1 ;;
      esac
      alias_files+=("$aliases_dir/${category_name}_aliases.zsh")
    done
  fi
  # Check every requested file before changing the current shell.
  for alias_file in "${alias_files[@]}"; do
    [ -r "$alias_file" ] || { echo "Error: Alias file not found: $alias_file" >&2; return 1; }
  done
  for alias_file in "${alias_files[@]}"; do
    source "$alias_file" || return
    loaded_count=$((loaded_count + 1))
  done
  printf 'Reloaded %s alias files.\n' "$loaded_count"
}

alias aliases-reload='_help_aliases_reload' # Reload all aliases or selected categories in the current shell
