# Description: Directory navigation and file listing aliases for efficient filesystem operations.

# 目录导航
alias ..='() {
  echo "Navigate up one directory.\nUsage:\n .."
  cd ..
}'  # Navigate up one directory
alias ...='() {
  echo "Navigate up two directories.\nUsage:\n ..."
  cd ../..
}'  # Navigate up two directories
alias ~='() {
  echo "Navigate to home directory.\nUsage:\n ~"
  cd ~
}'  # Navigate to home directory

# 创建并进入文件夹
alias mkcd='() {
  if [ $# -eq 0 ]; then
    echo "Create a directory and navigate into it.\nUsage:\n mkcd <directory_name>"
    return 0
  fi
  mkdir -p "$1" && cd "$1"
}'  # Create a directory and navigate into it

# 列表显示
alias ll='command ls -lh' # List files with human-readable sizes
alias la='command ls -lah' # Include hidden files
alias lsa='command ls -1lah' # Include hidden files in one column
alias lsdir='() {
  echo "List only directories.\nUsage:\n lsdir [directory_path]"
  ls -1d ${1:-./}*/
}'  # List only directories
alias lsfile='() {
  echo "List only files in the specified directory.\nUsage:\n lsfile [directory_path]"
  ls -1p ${1:-./} | grep -v /
}'  # List only files

# Directory size and tree depth share one implementation per operation.
_directory_aliases_du_depth() {
  local depth="${1:-}"
  [ $# -gt 0 ] && shift
  if [ -z "$depth" ] || [ "$depth" = "--help" ] || [ "$depth" = "-h" ] || [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: du-depth <depth> [directory:.] [--sort]"
    return 0
  fi
  if ! [[ "$depth" =~ ^[0-9]+$ ]]; then
    echo "Error: Depth must be a non-negative integer." >&2
    return 1
  fi
  local target_dir="." sort_output=0
  if [ $# -gt 0 ] && [ "$1" != "--sort" ]; then
    target_dir="$1"
    shift
  fi
  if [ "${1:-}" = "--sort" ]; then
    sort_output=1
    shift
  fi
  if [ $# -gt 0 ]; then
    echo "Usage: du-depth <depth> [directory:.] [--sort]" >&2
    return 1
  fi
  local depth_option="--max-depth=$depth"
  [ "$(uname)" = "Darwin" ] && depth_option="-d$depth"
  if [ "$sort_output" -eq 1 ]; then
    (set -o pipefail; command du -h "$depth_option" -- "$target_dir" | sort -hr)
  else
    command du -h "$depth_option" -- "$target_dir"
  fi
}

_directory_aliases_du_sorted() {
  local depth="$1"
  shift
  _directory_aliases_du_depth "$depth" "${1:-.}" --sort
}

alias du-depth='_directory_aliases_du_depth' # Directory size at a chosen depth
alias du1='_directory_aliases_du_depth 1' # Directory size at depth 1
alias du2='_directory_aliases_du_depth 2' # Directory size at depth 2
alias du3='_directory_aliases_du_depth 3' # Directory size at depth 3
alias du_sorted='_directory_aliases_du_sorted 1' # Sorted directory sizes at depth 1
alias du_sorted2='_directory_aliases_du_sorted 2' # Sorted directory sizes at depth 2
alias dutl='command du -sh' # Total directory size

_directory_aliases_tree_depth() {
  local depth="${1:-}"
  [ $# -gt 0 ] && shift
  case "$depth" in
    -h|--help|"") echo "Usage: tree-depth <depth> [directory:.]"; return 0 ;;
  esac
  if ! [[ "$depth" =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: Depth must be a positive integer." >&2
    return 1
  fi
  command tree -L "$depth" "$@"
}

alias tree-depth='_directory_aliases_tree_depth' # Directory tree with configurable depth
alias tree1='_directory_aliases_tree_depth 1' # Directory tree at depth 1
alias tree2='_directory_aliases_tree_depth 2' # Directory tree at depth 2
alias tree3='_directory_aliases_tree_depth 3' # Directory tree at depth 3
alias tree4='_directory_aliases_tree_depth 4' # Directory tree at depth 4
alias tree5='_directory_aliases_tree_depth 5' # Directory tree at depth 5
alias tree6='_directory_aliases_tree_depth 6' # Directory tree at depth 6

# 监视目录变化
alias watchsize='() {
  echo "Monitor directory size changes.\nUsage:\n watchsize [directory_path]"
  watch -d -n 1 du -sh ${@:-./}
}'  # Monitor directory size changes
alias watchdf='() {
  echo "Monitor disk usage.\nUsage:\n watchdf"
  watch -d -n 1 df -h
}'  # Monitor disk usage
alias w_fcount='() {
  if [ $# -eq 0 ]; then
    echo "Monitor file count in target directory.\nUsage:\n w_fcount <target_directory> [interval_seconds]"
    return 0
  fi
  target_dir="${1}"
  interval="${2:-1}"
  echo "Monitoring file count in directory: $target_dir (updating every $interval seconds)"
  watch -n "$interval" "find \"$target_dir\" -type f -print | wc -l | xargs echo \"File count => \""
}'  # Monitor file count in target directory

alias w_fcount_ext='() {
  if [ $# -eq 0 ]; then
    echo "Monitor count of files with specific extension.\nUsage:\n w_fcount_ext <file_extension> [target_directory] [interval_seconds]"
    return 0
  fi
  file_ext="${1}"
  target_dir="${2:-./}"
  interval="${3:-1}"
  echo "Monitoring count of files with .$file_ext extension in directory: $target_dir (updating every $interval seconds)"
  watch -n "$interval" "find \"$target_dir\" -type f -name \"*.$file_ext\" -print | wc -l | xargs echo \"File count => \""
}'  # Monitor count of files with specific extension

# Merge matching subdirectories
alias merge-matching-dirs='() {
  echo -e "Merge contents of matching subdirectories into a target directory.\nUsage:\n merge-matching-dirs [pattern:codegen-*] [target_dir:./merged/] [source_dir:.] [maxdepth:1]"
  echo -e "Examples:\n merge-matching-dirs\n -> Merge all codegen-* directories from current directory to ./merged/"
  echo -e " merge-matching-dirs \"test-*\" \"./combined/\" \".\" 2\n -> Merge test-* directories (maxdepth 2) to ./combined/"

  local pattern="${1:-codegen-*}"
  local target_dir="${2:-./merged/}"
  local source_dir="${3:-.}"
  local maxdepth="${4:-1}"

  # Validate source directory
  if [ ! -d "$source_dir" ]; then
    echo "Error: Source directory does not exist: $source_dir" >&2
    return 1
  fi

  # Validate maxdepth is a positive integer
  if ! [[ "$maxdepth" =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: maxdepth must be a positive integer, got: $maxdepth" >&2
    return 1
  fi

  # Create target directory if it does not exist
  if [ ! -d "$target_dir" ]; then
    echo "Creating target directory: $target_dir"
    mkdir -p "$target_dir"
    if [ $? -ne 0 ]; then
      echo "Error: Failed to create target directory: $target_dir" >&2
      return 1
    fi
  fi

  # Check if rsync is available
  if ! command -v rsync >/dev/null 2>&1; then
    echo "Error: rsync command not found. Please install rsync first." >&2
    return 1
  fi

  # Check if find is available
  if ! command -v find >/dev/null 2>&1; then
    echo "Error: find command not found." >&2
    return 1
  fi

  echo "Merging directories matching pattern: $pattern"
  echo "Source directory: $source_dir"
  echo "Target directory: $target_dir"
  echo "Max depth: $maxdepth"
  echo ""

  # Find and merge matching directories
  local merge_count=0
  local merge_failed=0

  while IFS= read -r dir_path; do
    if [ -n "$dir_path" ] && [ -d "$dir_path" ]; then
      echo "Merging: $dir_path -> $target_dir"
      rsync -av --ignore-existing "$dir_path/" "$target_dir"
      if [ $? -eq 0 ]; then
        merge_count=$((merge_count + 1))
        echo "Successfully merged: $dir_path"
      else
        merge_failed=$((merge_failed + 1))
        echo "Error: Failed to merge: $dir_path" >&2
      fi
      echo ""
    fi
  done < <(find "$source_dir" -maxdepth "$maxdepth" -type d -name "$pattern" 2>/dev/null)

  if [ $merge_count -eq 0 ] && [ $merge_failed -eq 0 ]; then
    echo "No directories found matching pattern: $pattern" >&2
    return 1
  fi

  echo "Merge completed: $merge_count directory(ies) merged successfully"
  if [ $merge_failed -gt 0 ]; then
    echo "Warning: $merge_failed directory(ies) failed to merge" >&2
    return 1
  fi

  return 0
}'  # Merge contents of matching subdirectories into a target directory


# Help function for directory aliases
alias dir-help='() {
  echo "Directory Management Aliases Help"
  echo "=============================="
  echo "Available commands:"
  echo "  ..                - Navigate up one directory"
  echo "  ...               - Navigate up two directories"
  echo "  ~                 - Navigate to home directory"
  echo "  mkcd              - Create a directory and navigate into it"
  echo "  ll                - List files in long format with human-readable sizes"
  echo "  la                - List all files including hidden ones"
  echo "  lsa               - List all files including hidden ones in single column"
  echo "  lsdir             - List only directories"
  echo "  lsfile            - List only files in the specified directory"
  echo "  du-depth          - Directory size with configurable depth and optional --sort"
  echo "  du1               - Show size of first-level subdirectories"
  echo "  du2               - Show size of second-level subdirectories"
  echo "  du3               - Show size of third-level subdirectories"
  echo "  du_sorted         - Sort directories by size"
  echo "  du_sorted2        - Sort second-level directories by size"
  echo "  dutl              - Calculate total size of a directory"
  echo "  tree-depth        - Directory tree with configurable depth"
  echo "  tree1             - Display directory tree with depth 1"
  echo "  tree2             - Display directory tree with depth 2"
  echo "  tree3             - Display directory tree with depth 3"
  echo "  tree4             - Display directory tree with depth 4"
  echo "  tree5             - Display directory tree with depth 5"
  echo "  tree6             - Display directory tree with depth 6"
  echo "  watchsize         - Monitor directory size changes"
  echo "  watchdf           - Monitor disk usage"
  echo "  w_fcount          - Monitor file count in target directory"
  echo "  w_fcount_ext      - Monitor count of files with specific extension"
  echo "  merge-matching-dirs - Merge contents of matching subdirectories into a target directory"
  echo "  dir-help          - Display this help message"
}' # Display help for directory management aliases
