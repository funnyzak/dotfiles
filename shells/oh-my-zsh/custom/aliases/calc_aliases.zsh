# Description: Calculation aliases for arithmetic, number bases, percentages, and temperatures.

_calc_aliases_evaluate() {
  local result
  result=$(printf '%s\n' "$1" | bc -l) || return
  if [ -z "$result" ]; then
    echo "Error: Expression produced no result." >&2
    return 1
  fi
  printf '%s\n' "$result"
}

_calc_aliases_expression() {
  local mode="$1"
  shift
  if [ $# -ne 1 ] || [ -z "$1" ]; then
    echo "Usage: calc-$mode <expression>" >&2
    return 1
  fi
  local result
  result=$(_calc_aliases_evaluate "$1") || return
  case "$mode" in
    basic) printf '%s\n' "$result" | sed '/\./ s/\.\{0,1\}0\{1,\}$//' ;;
    scientific) printf '%.10g\n' "$result" ;;
  esac
}

alias calc-basic='_calc_aliases_expression basic' # Evaluate a bc expression
alias calc-scientific='_calc_aliases_expression scientific' # Evaluate with ten significant digits

# Python preserves integer precision and uses conventional digits through base 36.
_calc_aliases_convert() {
  local from_base="$1" to_base="$2" prefix="$3"
  shift 3
  if [ $# -ne 1 ] || [ -z "$1" ]; then
    echo "Usage: calc-base-convert <number> <from_base:2-36> <to_base:2-36>" >&2
    return 1
  fi
  python3 - "$1" "$from_base" "$to_base" "$prefix" <<'PY'
import sys

number, source, target, prefix = sys.argv[1:]
digits = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
try:
  if not source.isdecimal() or not target.isdecimal():
    raise ValueError("Bases must be integers between 2 and 36.")
  source, target = int(source), int(target)
  if not (2 <= source <= 36 and 2 <= target <= 36):
    raise ValueError("Bases must be integers between 2 and 36.")
  number = number.upper()
  if (source == 16 and number.startswith("0X")) or (source == 2 and number.startswith("0B")):
    number = number[2:]
  if not number or any(digit not in digits[:source] for digit in number):
    raise ValueError(f"Input contains digits invalid for base {source}.")
  value = int(number, source)
except ValueError as error:
  print(f"Error: {error}", file=sys.stderr)
  sys.exit(1)

result = ""
while value:
  value, remainder = divmod(value, target)
  result = digits[remainder] + result
print(prefix + (result or "0"))
PY
}

_calc_aliases_base_convert() {
  if [ $# -ne 3 ]; then
    echo "Usage: calc-base-convert <number> <from_base:2-36> <to_base:2-36>" >&2
    return 1
  fi
  _calc_aliases_convert "$2" "$3" "" "$1"
}

alias calc-base-convert='_calc_aliases_base_convert' # Convert a non-negative integer between bases 2-36
alias calc-hex='_calc_aliases_convert 10 16 0x' # Convert decimal to hexadecimal
alias calc-bin='_calc_aliases_convert 10 2 ""' # Convert decimal to binary
alias calc-oct='_calc_aliases_convert 10 8 0' # Convert decimal to octal
alias calc-from-hex='_calc_aliases_convert 16 10 ""' # Convert hexadecimal to decimal
alias calc-from-bin='_calc_aliases_convert 2 10 ""' # Convert binary to decimal
alias calc-from-oct='_calc_aliases_convert 8 10 ""' # Convert octal to decimal

_calc_aliases_validate_numbers() {
  local value
  for value in "$@"; do
    if ! [[ "$value" =~ ^-?([0-9]+([.][0-9]*)?|[.][0-9]+)$ ]]; then
      echo "Error: Expected a number, got: $value" >&2
      return 1
    fi
  done
}

_calc_aliases_percentage() {
  if [ $# -lt 2 ] || [ $# -gt 3 ]; then
    echo "Usage: calc-percentage <value> <total> | <value> <percent> % | <old> <new> change" >&2
    return 1
  fi
  _calc_aliases_validate_numbers "$1" "$2" || return
  local mode="${3:-ratio}" expression result
  case "$mode" in
    ratio) expression="($1 * 100) / $2" ;;
    %) expression="($1 * $2) / 100" ;;
    change) expression="(($2 - $1) * 100) / $1" ;;
    *) echo "Error: Mode must be % or change, or omitted for a ratio." >&2; return 1 ;;
  esac
  result=$(_calc_aliases_evaluate "scale=2; $expression") || return
  case "$mode" in
    ratio) printf '%s is %s%% of %s\n' "$1" "$result" "$2" ;;
    %) printf '%s%% of %s is %s\n' "$2" "$1" "$result" ;;
    change) printf 'Change from %s to %s is %s%%\n' "$1" "$2" "$result" ;;
  esac
}

alias calc-percentage='_calc_aliases_percentage' # Calculate a percentage, percentage value, or percentage change

_calc_aliases_temperature() {
  if [ $# -ne 3 ]; then
    echo "Usage: calc-temperature <value> <from:C|F|K> <to:C|F|K>" >&2
    return 1
  fi
  _calc_aliases_validate_numbers "$1" || return
  local value="$1" from to celsius result suffix
  from=$(printf '%s' "$2" | tr '[:lower:]' '[:upper:]')
  to=$(printf '%s' "$3" | tr '[:lower:]' '[:upper:]')
  case "$from:$to" in
    [CFK]:[CFK]) ;;
    *) echo "Error: Units must be C, F, or K." >&2; return 1 ;;
  esac
  if [ "$from" = "$to" ]; then
    result="$value"
  else
    case "$from" in
      C) celsius="$value" ;;
      F) celsius="(($value - 32) * 5 / 9)" ;;
      K) celsius="($value - 273.15)" ;;
    esac
    case "$to" in
      C) result="$celsius" ;;
      F) result="($celsius * 9 / 5) + 32" ;;
      K) result="$celsius + 273.15" ;;
    esac
    result=$(_calc_aliases_evaluate "scale=2; $result") || return
  fi
  case "$to" in
    C) suffix='°C' ;;
    F) suffix='°F' ;;
    K) suffix=' K' ;;
  esac
  printf '%s%s\n' "$result" "$suffix"
}

alias calc-temperature='_calc_aliases_temperature' # Convert Celsius, Fahrenheit, or Kelvin (case-insensitive)

_calc_aliases_help() {
  cat <<'HELP'
Calculator aliases (math requires bc; base conversions require python3):
  calc-basic <expression>                 Evaluate arithmetic, e.g. "1 / 8"
  calc-scientific <expression>            Evaluate sqrt(x), s(x), c(x), l(x), e(x)
  calc-base-convert <number> <from> <to>  Convert a non-negative integer, bases 2-36
  calc-hex|calc-bin|calc-oct <decimal>     Convert decimal to hex, binary, or octal
  calc-from-hex|calc-from-bin|calc-from-oct <number>
                                         Convert back to decimal; 0x/0b prefixes accepted
  calc-percentage <value> <total>         Calculate value as a percentage of total
  calc-percentage <value> <percent> %     Calculate a percentage of value
  calc-percentage <old> <new> change      Calculate percentage change
  calc-temperature <value> <from> <to>    Convert C, F, or K; unit names ignore case
HELP
}

alias calc-help='_calc_aliases_help' # Display calculator commands and dependencies
