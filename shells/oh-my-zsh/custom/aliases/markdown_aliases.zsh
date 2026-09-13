# Description: Convert documents with markitdown and extract Markdown tables of contents. See md-help.

_markdown_check_markitdown() {
  command -v markitdown >/dev/null 2>&1 && return 0
  printf '%s\n' 'Error: Install markitdown with: pip install "markitdown[all]"' >&2
  return 1
}

_markdown_validate_file() {
  if [[ ! -f "$1" || ! -r "$1" ]]; then
    printf 'Error: File is missing or unreadable: %s\n' "$1" >&2
    return 1
  fi
}

_markdown_get_supported_extensions() {
  printf '%s\n' 'pdf pptx docx xlsx xls html txt csv json xml epub'
}

# Publish only completed conversions; keep diagnostics out of Markdown output.
_markdown_convert_single_file() (
  local input_file="$1" output_dir="$2" show_errors="$3" verbose="$4"
  local base_name="${input_file##*/}" output_file temp_file result output_mode
  _markdown_validate_file "$input_file" || return
  mkdir -p -- "$output_dir" || return
  output_file="$output_dir/${base_name%.*}.md"
  if [[ "$input_file" -ef "$output_file" ]]; then
    printf 'Error: Input and output are the same file: %s\n' "$input_file" >&2
    return 1
  fi
  temp_file=$(mktemp "$output_dir/.md-convert.XXXXXX") || return
  trap 'rm -f -- "$temp_file"' EXIT
  [[ "$verbose" = true ]] && printf 'Converting: %s -> %s\n' "$input_file" "$output_file"
  if [[ "$show_errors" = true ]]; then
    markitdown "$input_file" > "$temp_file"
  else
    markitdown "$input_file" > "$temp_file" 2>/dev/null
  fi
  result=$?
  if [[ "$result" -ne 0 ]]; then
    printf 'Error: Conversion failed (%s): %s\n' "$result" "$input_file" >&2
    [[ "$show_errors" = true ]] || printf '%s\n' 'Use -e to show converter diagnostics.' >&2
    return "$result"
  fi
  if [[ -d "$output_file" || -L "$output_file" ]]; then
    printf 'Error: Output is a directory or symbolic link: %s\n' "$output_file" >&2
    return 1
  fi
  if [[ -e "$output_file" ]]; then
    case "$OSTYPE" in
      darwin*) output_mode=$(stat -f '%Lp' "$output_file") || return ;;
      *) output_mode=$(stat -c '%a' "$output_file") || return ;;
    esac
    chmod "$output_mode" "$temp_file" || return
  else
    # An omitted who in chmod applies the current umask to normal file modes.
    chmod "=rw" "$temp_file" || return
  fi
  mv -f -- "$temp_file" "$output_file"
)

_markdown_aliases_convert() (
  local output_dir="" formats="" recursive=false verbose=false show_errors=false quiet=false
  local input_paths=() find_conditions=() find_args=() input_path extension found_file target_dir root_dir
  local processed_files=0 failed_files=0 result=0 conversion_result temp_dir
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help) _markdown_aliases_help; return 0 ;;
      -o|--output|-f|--format)
        if [[ $# -lt 2 || -z "$2" || "$2" = -* ]]; then
          printf 'Error: %s requires a value.\n' "$1" >&2
          return 1
        fi
        case "$1" in
          -o|--output) output_dir="$2" ;;
          *) formats="$2" ;;
        esac
        shift 2
        ;;
      -r|--recursive) recursive=true; shift ;;
      -v|--verbose) verbose=true; shift ;;
      -e|--show-errors) show_errors=true; shift ;;
      -q|--quiet) quiet=true; shift ;;
      --) shift; input_paths+=("$@"); break ;;
      -*) printf 'Error: Unknown option: %s\n' "$1" >&2; return 1 ;;
      *) input_paths+=("$1"); shift ;;
    esac
  done
  _markdown_check_markitdown || return
  [[ ${#input_paths[@]} -gt 0 ]] || input_paths=(.)
  [[ -n "$formats" ]] || formats=$(_markdown_get_supported_extensions)
  [[ "$quiet" = false ]] || verbose=false
  # Build find arguments directly; paths and format text are never shell code.
  while IFS= read -r extension; do
    [[ -n "$extension" ]] || continue
    case "$extension" in
      *[!a-zA-Z0-9]*) printf 'Error: Invalid file extension: %s\n' "$extension" >&2; return 1 ;;
    esac
    [[ ${#find_conditions[@]} -eq 0 ]] || find_conditions+=(-o)
    find_conditions+=(-iname "*.$extension")
  done < <(printf '%s\n' "$formats" | tr ', ' '\n\n')
  if [[ ${#find_conditions[@]} -eq 0 ]]; then
    printf '%s\n' 'Error: At least one file extension is required.' >&2
    return 1
  fi
  temp_dir=$(mktemp -d) || return
  trap 'rm -rf -- "$temp_dir"' EXIT
  for input_path in "${input_paths[@]}"; do
    # Prefix relative paths so leading dashes cannot become command options.
    case "$input_path" in /*|./*|../*) ;; *) input_path="./$input_path" ;; esac
    root_dir=""
    if [[ -f "$input_path" ]]; then
      printf '%s\0' "$input_path" > "$temp_dir/files" || return
    elif [[ -d "$input_path" ]]; then
      root_dir="${input_path%/}/"
      find_args=("$input_path")
      [[ "$recursive" = true ]] || find_args+=(-maxdepth 1)
      find "${find_args[@]}" -type f \( "${find_conditions[@]}" \) -print0 > "$temp_dir/files"
      conversion_result=$?
      if [[ "$conversion_result" -ne 0 ]]; then
        failed_files=$((failed_files + 1))
        result="$conversion_result"
        continue
      fi
    else
      printf 'Error: Path does not exist: %s\n' "$input_path" >&2
      failed_files=$((failed_files + 1))
      result=1
      continue
    fi
    while IFS= read -r -d '' found_file; do
      target_dir="${found_file%/*}"
      if [[ -n "$output_dir" ]]; then
        target_dir="$output_dir"
        if [[ -n "$root_dir" ]]; then
          local relative_file="${found_file#"$root_dir"}"
          [[ "$relative_file" != */* ]] || target_dir="$output_dir/${relative_file%/*}"
        fi
      fi
      [[ "$quiet" = true ]] || printf 'Processing: %s\n' "$found_file"
      _markdown_convert_single_file "$found_file" "$target_dir" "$show_errors" "$verbose"
      conversion_result=$?
      if [[ "$conversion_result" -eq 0 ]]; then
        processed_files=$((processed_files + 1))
      else
        failed_files=$((failed_files + 1))
        result="$conversion_result"
      fi
    done < "$temp_dir/files"
  done
  [[ "$quiet" = true ]] || printf 'Converted: %s; failed: %s\n' "$processed_files" "$failed_files"
  return "$result"
)

_markdown_aliases_help() {
  cat <<'HELP'
Markdown aliases:
  md-convert [options] [files/directories...]  Convert documents (default: .)
    -o, --output <dir>  Output directory (default: beside each source)
    -f, --format <list> Directory formats, comma/space separated
    -r, --recursive    Include subdirectories and preserve their structure
    -v, --verbose      Show output paths
    -e, --show-errors  Show converter diagnostics on stderr
    -q, --quiet        Suppress progress; failures still return nonzero
    --                End options, for filenames beginning with a dash
  md-toc [options] <file>  Extract ATX headings, excluding fenced code
    -n, --numbered     Number headings
    -d, --depth <1-6>  Maximum displayed heading depth (default: 6)
    -l, --links        Include heading anchors
  md-version          Show installed markitdown version
  md-check            Check converter availability
  md-help, md-aliases  Show this help

Examples:
  md-convert -r -f pdf,docx -o ./output ./docs
  md-convert -q -e document.pdf
  md-toc -n -l -d 3 README.md

Successful conversions replace existing output; failed conversions preserve it.
HELP
  printf 'Supported formats: %s\n' "$(_markdown_get_supported_extensions)"
}

_markdown_aliases_version() {
  _markdown_check_markitdown || return
  markitdown --version 2>/dev/null && return 0
  local python_command
  for python_command in python3 python; do
    if command -v "$python_command" >/dev/null 2>&1; then
      "$python_command" -c 'from importlib.metadata import version; print("markitdown", version("markitdown"))'
      return $?
    fi
  done
  printf '%s\n' 'Error: Cannot retrieve markitdown version.' >&2
  return 1
}

_markdown_aliases_check() {
  _markdown_check_markitdown || return
  printf 'markitdown: %s\n' "$(command -v markitdown)"
  printf 'Supported formats: %s\n' "$(_markdown_get_supported_extensions)"
}

_markdown_aliases_toc() {
  local markdown_file="" numbered=false max_depth=6 include_links=false
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help) _markdown_aliases_help; return 0 ;;
      -n|--numbered) numbered=true; shift ;;
      -l|--links) include_links=true; shift ;;
      -d|--depth)
        if [[ $# -lt 2 || "$2" != [1-6] ]]; then
          printf '%s\n' 'Error: Depth must be between 1 and 6.' >&2
          return 1
        fi
        max_depth="$2"; shift 2
        ;;
      --) shift; break ;;
      -*) printf 'Error: Unknown option: %s\n' "$1" >&2; return 1 ;;
      *)
        if [[ -n "$markdown_file" ]]; then
          printf '%s\n' 'Error: Only one Markdown file is supported.' >&2
          return 1
        fi
        markdown_file="$1"; shift
        ;;
    esac
  done
  if [[ $# -gt 0 ]]; then
    if [[ $# -ne 1 || -n "$markdown_file" ]]; then
      printf '%s\n' 'Error: Only one Markdown file is supported.' >&2
      return 1
    fi
    markdown_file="$1"
  fi
  _markdown_validate_file "$markdown_file" || return
  # One pass avoids temporary files and per-heading grep/sed/seq processes.
  awk -v numbered="$numbered" -v max_depth="$max_depth" -v links="$include_links" '
    {
      line = $0
      sub(/\r$/, "", line)
      sub(/^ {0,3}/, "", line)
      if (match(line, /^`{3,}|^~{3,}/)) {
        marker = substr(line, 1, 1)
        if (fence == "") { fence = marker; fence_length = RLENGTH }
        else if (marker == fence && RLENGTH >= fence_length && substr(line, RLENGTH + 1) ~ /^[ \t]*$/) { fence = "" }
        next
      }
      if (fence != "" || !match(line, /^#{1,6}([ \t]|$)/)) next
      match(line, /^#+/)
      level = RLENGTH
      text = substr(line, level + 1)
      sub(/^[ \t]+/, "", text)
      sub(/[ \t]+#+[ \t]*$/, "", text)
      sub(/[ \t]+$/, "", text)
      if (text == "") next
      total++
      for (i = level + 1; i <= 6; i++) numbers[i] = 0
      numbers[level]++
      indent = ""
      for (i = 1; i < level; i++) indent = indent "  "
      if (links == "true") {
        anchor = tolower(text)
        gsub(/[!"#$%&()*+,.\/:;<=>?@^`{|}~]/, "", anchor)
        gsub(/[\[\]\\]/, "", anchor)
        gsub(sprintf("%c", 39), "", anchor)
        gsub(/[ \t]/, "-", anchor)
        base = anchor
        suffix = 0
        while (used[anchor]) anchor = base "-" ++suffix
        used[anchor] = 1
        if (anchor != "") text = "[" text "](#" anchor ")"
      }
      if (level > max_depth) next
      if (numbered == "true") {
        number = ""
        for (i = 1; i <= level; i++) number = number (i > 1 ? "." : "") (numbers[i] + 0)
        print indent number ". " text
      } else {
        dashes = ""
        for (i = 1; i <= level * 2; i++) dashes = dashes "-"
        print indent dashes " " text
      }
    }
    END { print "Total headings found: " (total + 0) }
  ' < "$markdown_file"
}

alias md-convert='_markdown_aliases_convert' # Convert files or directories to Markdown
alias md-toc='_markdown_aliases_toc' # Extract headings without fenced-code examples
alias md-version='_markdown_aliases_version' # Show the installed markitdown version
alias md-check='_markdown_aliases_check' # Check markitdown availability
alias md-help='_markdown_aliases_help' # Show Markdown conversion and TOC help
alias md-aliases='_markdown_aliases_help' # Compatibility entry for Markdown help
