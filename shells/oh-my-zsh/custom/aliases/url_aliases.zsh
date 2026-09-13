# Description: URL services and functions for URL shortening, validation, encoding/decoding and analysis. Use `url-help` for more information.

#===================================
# URL utilities and helpers
#===================================

# Helper function for URL validation
_url_validate_url() {
  if [[ "$1" =~ ^https?:// ]]; then
    return 0
  else
    echo "Error: URL must start with http:// or https://" >&2
    return 1
  fi
}

# Helper function for checking required commands
_url_check_command() {
  if ! command -v "$1" &>/dev/null; then
    echo "Error: Required command '$1' not found. Please install it first." >&2
    return 1
  fi
  return 0
}

# Helper function to check network connectivity
_url_check_connectivity() {
  local test_url="${1:-https://www.google.com}"
  if ! curl --silent --head --fail "$test_url" >/dev/null 2>&1; then
    echo "Error: Network connectivity issue. Cannot connect to $test_url" >&2
    return 1
  fi
  return 0
}

#===================================
# URL shortening services
#===================================

# Generate short URL using YOURLS
_url_aliases_url_s_yourls() {
  echo "Generate short URL using YOURLS.
Usage:
 url-s-yourls <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if [ -z "$YOURLS_BASE_URL" ] || [ -z "$YOURLS_TOKEN" ]; then
    echo "Error: YOURLS_BASE_URL and YOURLS_TOKEN environment variables must be set." >&2
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "$YOURLS_BASE_URL"; then
    return 1
  fi

  curl -X POST "$YOURLS_BASE_URL/yourls-api.php" --data "format=json&signature=$YOURLS_TOKEN&action=shorturl&url=$1" | jq .
}

alias url-s-yourls='_url_aliases_url_s_yourls' # Generate short URL using YOURLS

# Helper function: Create short URL via Sink API (POST /api/link/create)
# Ref: https://github.com/miantiao-me/Sink/blob/master/docs/api.md
shorten_url_by_sink() {
  local base_url="$1"
  local token="$2"
  local long_url="$3"
  local custom_slug="${4:-}"

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if ! _url_check_connectivity "${base_url}"; then
    return 1
  fi

  base_url="${base_url%/}"

  local json_body
  if [ -n "$custom_slug" ]; then
    json_body=$(jq -n --arg url "$long_url" --arg slug "$custom_slug" "{url: \$url, slug: \$slug}")
  else
    json_body=$(jq -n --arg url "$long_url" "{url: \$url}")
  fi

  local resp
  resp=$(curl -s -w "\n%{http_code}" -X POST "${base_url}/api/link/create" \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: application/json" \
    -d "${json_body}")

  local http_code
  http_code=$(echo "$resp" | tail -n1)
  local body
  body=$(echo "$resp" | sed '$d')

  if [ "$http_code" != "200" ] && [ "$http_code" != "201" ]; then
    echo "Error: Sink API request failed (HTTP ${http_code})" >&2
    if [ -n "$body" ]; then
      echo "$body" | jq . 2>/dev/null || echo "$body" >&2
    fi
    return 1
  fi

  local short_slug
  short_slug=$(echo "$body" | jq -r '.link.slug // empty')
  if [ -z "$short_slug" ]; then
    echo "Error: Invalid response from Sink API" >&2
    echo "$body" | jq . 2>/dev/null || echo "$body" >&2
    return 1
  fi

  echo "${base_url}/${short_slug}"
}

# Generate short URL using sink
_url_aliases_url_s_sink() {
  echo "Generate short URL using sink.
Usage:
 url-s-sink <url> [custom_code]"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if [ -z "$SINK_BASE_URL" ] || [ -z "$SINK_TOKEN" ]; then
    echo "Error: SINK_BASE_URL and SINK_TOKEN environment variables must be set." >&2
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  shorten_url_by_sink "$SINK_BASE_URL" "$SINK_TOKEN" "$@"
}

alias url-s-sink='_url_aliases_url_s_sink' # Generate short URL using sink

# Generate short URL using TinyURL
_url_aliases_url_s_tinyurl() {
  echo "Generate short URL using TinyURL.
Usage:
 url-s-tinyurl <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl"; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "https://tinyurl.com"; then
    return 1
  fi

  local result=$(curl -s "https://tinyurl.com/api-create.php?url=$1")
  if [ -z "$result" ]; then
    echo "Error: Failed to generate short URL" >&2
    return 1
  fi
  echo "$result"
}

alias url-s-tinyurl='_url_aliases_url_s_tinyurl' # Generate short URL using TinyURL

# Generate short URL using Bitly
_url_aliases_url_s_bitly() {
  echo "Generate short URL using Bitly.
Usage:
 url-s-bitly <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if [ -z "$BITLY_TOKEN" ]; then
    echo "Error: BITLY_TOKEN environment variable must be set." >&2
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "https://api-ssl.bitly.com"; then
    return 1
  fi

  curl -X POST "https://api-ssl.bitly.com/v4/shorten" \
    -H "Authorization: Bearer $BITLY_TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"long_url\": \"$1\"}" | jq .
}

alias url-s-bitly='_url_aliases_url_s_bitly' # Generate short URL using Bitly

_url_aliases_shorten_gd() {
  local service="$1" short_url
  shift
  if [ $# -eq 0 ] || [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "Usage: url-s-${service//./} <url>"
    [ $# -gt 0 ]; return $?
  fi
  _url_check_command curl || return 1
  _url_validate_url "$1" || return 1
  if ! short_url=$(curl -fsS --get "https://$service/create.php" \
      --data-urlencode "format=simple" --data-urlencode "url=$1"); then
    echo "Error: Failed to generate short URL using $service" >&2
    return 1
  fi
  if [ -z "$short_url" ] || [[ "$short_url" == *"Error"* ]]; then
    echo "Error: Failed to generate short URL: $short_url" >&2
    return 1
  fi
  printf "%s\n" "$short_url"
}

alias url-s-isgd='_url_aliases_shorten_gd is.gd' # Generate short URL using is.gd
alias url-s-vgd='_url_aliases_shorten_gd v.gd' # Generate short URL using v.gd

# Generate short URL using shrtco.de
_url_aliases_url_s_shrtcode() {
  echo "Generate short URL using shrtco.de.
Usage:
 url-s-shrtcode <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "https://api.shrtco.de"; then
    return 1
  fi

  curl -s "https://api.shrtco.de/v2/shorten?url=$1" | jq .
}

alias url-s-shrtcode='_url_aliases_url_s_shrtcode' # Generate short URL using shrtco.de

# Generate short URL using T2M
_url_aliases_url_s_t2m() {
  echo "Generate short URL using T2M.
Usage:
 url-s-t2m <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if [ -z "$T2M_API_KEY" ]; then
    echo "Error: T2M_API_KEY environment variable must be set." >&2
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "https://t2m.io"; then
    return 1
  fi

  curl -X POST "https://t2m.io/api/v1/shorten" \
    -H "Authorization: Bearer $T2M_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"long_url\": \"$1\"}" | jq .
}

alias url-s-t2m='_url_aliases_url_s_t2m' # Generate short URL using T2M

# Generate short URL using Rebrandly
_url_aliases_url_s_rebrandly() {
  echo "Generate short URL using Rebrandly.
Usage:
 url-s-rebrandly <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl" || ! _url_check_command "jq"; then
    return 1
  fi

  if [ -z "$REBRANDLY_API_KEY" ]; then
    echo "Error: REBRANDLY_API_KEY environment variable must be set." >&2
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  echo "Generating short URL for $1..."
  if ! _url_check_connectivity "https://api.rebrandly.com"; then
    return 1
  fi

  curl -X POST "https://api.rebrandly.com/v1/links" \
    -H "Content-Type: application/json" \
    -H "apikey: $REBRANDLY_API_KEY" \
    -d "{\"destination\": \"$1\"}" | jq .
}

alias url-s-rebrandly='_url_aliases_url_s_rebrandly' # Generate short URL using Rebrandly

#===================================
# URL encoding/decoding
#===================================

# URL encode a string
_url_aliases_url_encode() {
  echo "URL encode a string.
Usage:
 url-encode <text>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "python3"; then
    echo "Error: python3 is required for URL encoding" >&2
    return 1
  fi

  python3 -c "import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))" "$1"
}

alias url-encode='_url_aliases_url_encode' # URL encode a string

# URL decode a string
_url_aliases_url_decode() {
  echo "URL decode a string.
Usage:
 url-decode <encoded_text>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "python3"; then
    echo "Error: python3 is required for URL decoding" >&2
    return 1
  fi

  python3 -c "import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))" "$1"
}

alias url-decode='_url_aliases_url_decode' # URL decode a string

#===================================
# URL analysis and tools
#===================================

# Extract domain from URL
_url_aliases_url_extract_domain() {
  echo "Extract domain from URL.
Usage:
 url-extract-domain <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  python3 -c "import sys, urllib.parse; print(urllib.parse.urlparse(sys.argv[1]).netloc)" "$1"
}

alias url-extract-domain='_url_aliases_url_extract_domain' # Extract domain from URL

# Get URL status code
_url_aliases_url_status() {
  echo "Check HTTP status code of a URL.
Usage:
 url-status <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl"; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  local http_code
  http_code=$(curl -sS -o /dev/null -w "%{http_code}" "$1") || return $?
  echo "HTTP Status code for $1: $http_code"
}

alias url-status='_url_aliases_url_status' # Check HTTP status code of a URL

# Check if URL is accessible
_url_aliases_url_check() {
  echo "Check if a URL is accessible.
Usage:
 url-check <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl"; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  if curl --silent --head --fail "$1" >/dev/null; then
    echo "✅ URL is accessible: $1"
    return 0
  else
    echo "❌ URL is not accessible: $1"
    return 1
  fi
}

alias url-check='_url_aliases_url_check' # Check if URL is accessible

# Get URL headers
_url_aliases_url_headers() {
  echo "Get HTTP headers of a URL.
Usage:
 url-headers <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_check_command "curl"; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  curl -s -I "$1"
}

alias url-headers='_url_aliases_url_headers' # Get HTTP headers of a URL

# Open URL in default browser
_url_aliases_url_open() {
  echo "Open URL in default browser.
Usage:
 url-open <url>"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  if [[ "$OSTYPE" == "darwin"* ]]; then
    open "$1"
  elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    if command -v xdg-open &>/dev/null; then
      xdg-open "$1"
    else
      echo "Error: Could not determine how to open URLs on this system" >&2
      return 1
    fi
  else
    echo "Error: Unsupported operating system" >&2
    return 1
  fi
}

alias url-open='_url_aliases_url_open' # Open URL in default browser

# Get QR code for URL
_url_aliases_url_to_qr() {
  echo "Generate QR code for URL.
Usage:
 url-to-qr <url> [size:300]"

  if [ $# -eq 0 ]; then
    return 1
  fi

  if ! _url_validate_url "$1"; then
    return 1
  fi

  local url="$1"
  local size="${2:-300}"

  if ! _url_check_connectivity "https://api.qrserver.com"; then
    return 1
  fi

  local qr_url="https://api.qrserver.com/v1/create-qr-code/?size=${size}x${size}&data=${url}"

  echo "QR code URL: $qr_url"

  if [[ "$OSTYPE" == "darwin"* ]]; then
    open "$qr_url"
  elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    if command -v xdg-open &>/dev/null; then
      xdg-open "$qr_url"
    else
      echo "QR code generated but cannot open automatically on this system"
      echo "Visit: $qr_url"
    fi
  else
    echo "QR code generated but cannot open automatically on this system"
    echo "Visit: $qr_url"
  fi
}

alias url-to-qr='_url_aliases_url_to_qr' # Generate QR code for URL

#===================================
# URL help function
#===================================

# Show help for URL aliases
_url_aliases_url_help() {
  echo "URL Aliases Help"
  echo "================="
  echo ""
  echo "URL Shortening:"
  echo "  url-s-tinyurl <url>     - Shorten URL using TinyURL"
  echo "  url-s-bitly <url>       - Shorten URL using Bitly (requires BITLY_TOKEN)"
  echo "  url-s-isgd <url>        - Shorten URL using is.gd"
  echo "  url-s-vgd <url>         - Shorten URL using v.gd"
  echo "  url-s-shrtcode <url>    - Shorten URL using shrtco.de"
  echo "  url-s-yourls <url>      - Shorten URL using YOURLS (requires YOURLS_BASE_URL and YOURLS_TOKEN)"
  echo "  url-s-t2m <url>         - Shorten URL using T2M (requires T2M_API_KEY)"
  echo "  url-s-rebrandly <url>   - Shorten URL using Rebrandly (requires REBRANDLY_API_KEY)"
  echo "  url-s-sink <url>        - Shorten URL using sink (requires SINK_BASE_URL and SINK_TOKEN)"
  echo ""
  echo "URL Encoding/Decoding:"
  echo "  url-encode <text>             - URL encode a string"
  echo "  url-decode <encoded_text>     - URL decode a string"
  echo ""
  echo "URL Analysis and Tools:"
  echo "  url-extract-domain <url>      - Extract domain from URL"
  echo "  url-status <url>              - Check HTTP status code of a URL"
  echo "  url-check <url>               - Check if URL is accessible"
  echo "  url-headers <url>             - Get HTTP headers of a URL"
  echo "  url-open <url>                - Open URL in default browser"
  echo "  url-to-qr <url> [size:300]    - Generate QR code for URL"
}

alias url-help='_url_aliases_url_help' # Show help for URL aliases
