# Description: HTTP request related aliases for common operations like GET, POST, PUT, DELETE, file upload/download and API testing.

# Helper functions for request aliases
_show_error_request_aliases() {
  echo "$1" >&2
  return 1
}

_check_command_request_aliases() {
  if ! command -v "$1" &> /dev/null; then
    _show_error_request_aliases "Error: Required command \"$1\" not found. Please install it first."
    return 1
  fi
  return 0
}

_check_json_validity_request_aliases() {
  if ! echo "$1" | jq . >/dev/null 2>&1; then
    _show_error_request_aliases "Error: Invalid JSON format."
    return 1
  fi
  return 0
}

_format_json_request_aliases() {
  if ! _check_command_request_aliases jq; then
    echo "$1"
    return 1
  fi

  echo "$1" | jq .
  return 0
}

#===================================
# Basic HTTP Request Methods
#===================================

_request_aliases_req_send() {
  if [ $# -lt 2 ] || [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "Usage: req-send <GET|POST|PUT|DELETE|PATCH|HEAD> <url> [json_data] [curl_options...]"
    [ "$1" = "--help" ] || [ "$1" = "-h" ]; return $?
  fi
  local method="$1" url="$2" response
  local curl_args=(-sS)
  shift 2
  case "$method" in
    POST|PUT|PATCH)
      if [ $# -eq 0 ]; then
        _show_error_request_aliases "Error: $method requires JSON data."
        return 1
      fi
      _check_command_request_aliases jq || return 1
      _check_json_validity_request_aliases "$1" || return 1
      curl_args+=(-X "$method" -H "Content-Type: application/json" -d "$1")
      shift
      ;;
    GET) ;;
    DELETE) curl_args+=(-X DELETE) ;;
    HEAD) curl_args+=(-I) ;;
    *) _show_error_request_aliases "Error: Unsupported HTTP method: $method"; return 1 ;;
  esac
  _check_command_request_aliases curl || return 1
  if ! response=$(curl "${curl_args[@]}" "$url" "$@"); then
    _show_error_request_aliases "$method request failed for $url."
    return 1
  fi
  if [ "$method" != HEAD ] && command -v jq >/dev/null 2>&1 &&
      printf "%s\n" "$response" | jq . >/dev/null 2>&1; then
    printf "%s\n" "$response" | jq .
  else
    printf "%s\n" "$response"
  fi
}

alias req-send='_request_aliases_req_send' # Send an HTTP request with optional JSON data
alias req-get='_request_aliases_req_send GET' # Send HTTP GET request
alias req-post='_request_aliases_req_send POST' # Send HTTP POST request
alias req-put='_request_aliases_req_send PUT' # Send HTTP PUT request
alias req-delete='_request_aliases_req_send DELETE' # Send HTTP DELETE request
alias req-patch='_request_aliases_req_send PATCH' # Send HTTP PATCH request
alias req-head='_request_aliases_req_send HEAD' # Send HTTP HEAD request

#===================================
# File Upload and Download
#===================================

_request_aliases_req_upload_file() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -lt 2 ]; then
    echo -e "Upload a file using HTTP POST request.\nUsage:\n req-upload-file <url:required> <file_path:required> [form_field_name:file] [curl_options:optional]\nExamples:\n req-upload-file https://api.example.com/upload /path/to/file.jpg\n req-upload-file https://api.example.com/upload /path/to/file.jpg document -H \"Authorization: Bearer token\""
    return 1
  fi

  local url="$1"
  local file_path="$2"
  local field_name="${3:-file}"
  shift 3

  if [ ! -f "$file_path" ]; then
    _show_error_request_aliases "Error: File '$file_path' not found."
    return 1
  fi

  echo "Uploading file '$file_path' to $url..."
  local response
  response=$(curl -sS -X POST -F "$field_name=@$file_path" "$url" "$@")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "File upload failed. Check the URL, file path, and your internet connection."
    return 1
  fi

  # Try to format as JSON if possible
  if echo "$response" | jq . >/dev/null 2>&1; then
    echo "$response" | jq .
  else
    echo "$response"
  fi
}

alias req-upload-file='_request_aliases_req_upload_file' # Upload a file using HTTP POST request

_request_aliases_req_download_file() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -lt 2 ]; then
    echo -e "Download a file from URL.\nUsage:\n req-download-file <url:required> <output_path:required> [curl_options:optional]\nExamples:\n req-download-file https://example.com/file.zip ./downloads/file.zip\n req-download-file https://example.com/file.zip ./downloads/file.zip -H \"Authorization: Bearer token\""
    return 1
  fi

  local url="$1"
  local output_path="$2"
  shift 2

  # Create directory if it doesn"t exist
  local dir_path=$(dirname "$output_path")
  if [ ! -d "$dir_path" ]; then
    if ! mkdir -p "$dir_path"; then
      _show_error_request_aliases "Failed to create directory: $dir_path"
      return 1
    fi
  fi

  echo "Downloading file from $url to $output_path..."
  if ! curl -sS -L -o "$output_path" "$url" "$@"; then
    _show_error_request_aliases "Download failed. Check the URL and your internet connection."
    return 1
  fi

  echo "Download complete, saved to $output_path"
}

alias req-download-file='_request_aliases_req_download_file' # Download a file from URL

#===================================
# API Testing and Utilities
#===================================

_request_aliases_req_json() {
  if ! _check_command_request_aliases curl || ! _check_command_request_aliases jq; then
    return 1
  fi

  if [ $# -eq 0 ]; then
    echo -e "Send HTTP request and format JSON response.\nUsage:\n req-json <method:required> <url:required> [data:optional] [curl_options:optional]\nExamples:\n req-json GET https://api.example.com/users\n req-json POST https://api.example.com/users \"{your json data}\"\n req-json PUT https://api.example.com/users/1 \"{your json data}\" -H \"Authorization: Bearer token\""
    return 1
  fi

  local method=$(echo "$1" | tr "[:lower:]" "[:upper:]")
  local url="$2"
  local data=""
  local curl_args=()

  if [ -z "$method" ] || [ -z "$url" ]; then
    _show_error_request_aliases "Error: Method and URL are required."
    return 1
  fi

  shift 2

  # Check if the next argument is JSON data (for POST, PUT, PATCH)
  if [ "$method" = "POST" ] || [ "$method" = "PUT" ] || [ "$method" = "PATCH" ]; then
    if [ $# -gt 0 ]; then
      data="$1"
      shift

      # Validate JSON data
      if ! _check_json_validity_request_aliases "$data"; then
        return 1
      fi

      curl_args+=(-H "Content-Type: application/json" -d "$data")
    fi
  fi

  # Add remaining arguments as curl options
  while [ $# -gt 0 ]; do
    curl_args+=("$1")
    shift
  done

  echo "Sending $method request to $url..."
  local response
  response=$(curl -sS -X "$method" "${curl_args[@]}" "$url")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "$method request failed. Check the URL, data format, and your internet connection."
    return 1
  fi

  # Format JSON response
  if ! _format_json_request_aliases "$response"; then
    echo "$response"
  fi
}

alias req-json='_request_aliases_req_json' # Send HTTP request and format JSON response

_request_aliases_req_form() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -lt 2 ]; then
    echo -e "Send HTTP POST request with form data.\nUsage:\n req-form <url:required> <field1=value1:required> [field2=value2:optional] [curl_options:optional]\nExamples:\n req-form https://api.example.com/submit name=John email=john@example.com\n req-form https://api.example.com/submit name=John -H \"Authorization: Bearer token\""
    return 1
  fi

  local url="$1"
  shift

  local form_data=()
  local curl_args=()

  # Process arguments to separate form fields from curl options
  while [ $# -gt 0 ]; do
    if [[ "$1" == *=* ]]; then
      form_data+=("$1")
    else
      curl_args+=("$1")
    fi
    shift
  done

  echo "Sending POST form request to $url..."
  local response
  response=$(curl -sS -X POST "${form_data[@]/#/-d }" "${curl_args[@]}" "$url")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "Form submission failed. Check the URL, form data, and your internet connection."
    return 1
  fi

  # Try to format as JSON if possible
  if echo "$response" | jq . >/dev/null 2>&1; then
    echo "$response" | jq .
  else
    echo "$response"
  fi
}

alias req-form='_request_aliases_req_form' # Send HTTP POST request with form data


_request_aliases_req_auth() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -lt 3 ]; then
    echo -e "Send HTTP request with Basic Authentication.\nUsage:\n req-auth <method:required> <url:required> <username:required> <password:required> [curl_options:optional]\nExamples:\n req-auth GET https://api.example.com/secure user pass123\n req-auth POST https://api.example.com/secure user pass123 -d \"{your json data}\""
    return 1
  fi

  local method=$(echo "$1" | tr "[:lower:]" "[:upper:]")
  local url="$2"
  local username="$3"
  local password="$4"
  shift 4

  echo "Sending $method request to $url with Basic Authentication..."
  local response
  response=$(curl -sS -X "$method" -u "$username:$password" "$url" "$@")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "$method request with authentication failed. Check the URL, credentials, and your internet connection."
    return 1
  fi

  # Try to format as JSON if possible
  if echo "$response" | jq . >/dev/null 2>&1; then
    echo "$response" | jq .
  else
    echo "$response"
  fi
}

alias req-auth='_request_aliases_req_auth' # Send HTTP request with Basic Authentication

_request_aliases_req_token() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -lt 3 ]; then
    echo -e "Send HTTP request with Bearer Token Authentication.\nUsage:\n req-token <method:required> <url:required> <token:required> [curl_options:optional]\nExamples:\n req-token GET https://api.example.com/secure my_token_123\n req-token POST https://api.example.com/secure my_token_123 -d \"{your json data}\""
    return 1
  fi

  local method=$(echo "$1" | tr "[:lower:]" "[:upper:]")
  local url="$2"
  local token="$3"
  shift 3

  echo "Sending $method request to $url with Bearer Token..."
  local response
  response=$(curl -sS -X "$method" -H "Authorization: Bearer $token" "$url" "$@")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "$method request with token authentication failed. Check the URL, token, and your internet connection."
    return 1
  fi

  # Try to format as JSON if possible
  if echo "$response" | jq . >/dev/null 2>&1; then
    echo "$response" | jq .
  else
    echo "$response"
  fi
}

alias req-token='_request_aliases_req_token' # Send HTTP request with Bearer Token Authentication

_request_aliases_req_status() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -eq 0 ]; then
    echo -e "Check HTTP status code of a URL.\nUsage:\n req-status <url:required> [curl_options:optional]\nExamples:\n req-status https://example.com\n req-status https://api.example.com -H \"Authorization: Bearer token\""
    return 1
  fi

  local url="$1"
  shift

  echo "Checking HTTP status for $url..."
  local status_code
  status_code=$(curl -sS -o /dev/null -w "%{http_code}" "$url" "$@")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "Failed to check HTTP status. Check the URL and your internet connection."
    return 1
  fi

  echo "HTTP Status: $status_code"

  # Interpret status code
  if [ "$status_code" -ge 200 ] && [ "$status_code" -lt 300 ]; then
    echo "Success (2xx)"
  elif [ "$status_code" -ge 300 ] && [ "$status_code" -lt 400 ]; then
    echo "Redirection (3xx)"
  elif [ "$status_code" -ge 400 ] && [ "$status_code" -lt 500 ]; then
    echo "Client Error (4xx)"
  elif [ "$status_code" -ge 500 ]; then
    echo "Server Error (5xx)"
  fi
}

alias req-status='_request_aliases_req_status' # Check HTTP status code of a URL

_request_aliases_req_time() {
  if ! _check_command_request_aliases curl; then
    return 1
  fi

  if [ $# -eq 0 ]; then
    echo -e "Measure response time of a URL.\nUsage:\n req-time <url:required> [curl_options:optional]\nExamples:\n req-time https://example.com\n req-time https://api.example.com -H \"Authorization: Bearer token\""
    return 1
  fi

  local url="$1"
  shift

  echo "Measuring response time for $url..."
  local result
  result=$(curl -sS -o /dev/null -w "\nDNS Lookup: %{time_namelookup}s\nConnect: %{time_connect}s\nTLS Setup: %{time_appconnect}s\nPre-transfer: %{time_pretransfer}s\nRedirect: %{time_redirect}s\nStart Transfer: %{time_starttransfer}s\n\nTotal: %{time_total}s" "$url" "$@")
  local request_status=$?

  if [ $request_status -ne 0 ]; then
    _show_error_request_aliases "Failed to measure response time. Check the URL and your internet connection."
    return 1
  fi

  echo "$result"
}

alias req-time='_request_aliases_req_time' # Measure response time of a URL

#===================================
# Help and Documentation
#===================================

_request_aliases_req_help() {
  local help_text="HTTP Request Aliases Help
Basic HTTP Methods:
  req-send <method> <url> [json_data] [curl_options] - Unified HTTP request
  req-get    <url> [curl_options]                    - Send HTTP GET request
  req-post   <url> <json_data> [curl_options]        - Send HTTP POST request with JSON data
  req-put    <url> <json_data> [curl_options]        - Send HTTP PUT request with JSON data
  req-delete <url> [curl_options]                    - Send HTTP DELETE request
  req-patch  <url> <json_data> [curl_options]        - Send HTTP PATCH request with JSON data
  req-head   <url> [curl_options]                    - Get HTTP headers only

File Operations:
  req-upload-file   <url> <file_path> [field_name] [curl_options] - Upload a file
  req-download-file <url> <output_path> [curl_options]            - Download a file

API Testing and Utilities:
  req-json   <method> <url> [data] [curl_options]                      - Send request and format JSON response
  req-form   <url> <field1=value1> [field2=value2] [curl_options]     - Send form data
  req-auth   <method> <url> <username> <password> [curl_options]       - Basic Authentication
  req-token  <method> <url> <token> [curl_options]                     - Bearer Token Authentication
  req-status <url> [curl_options]                                      - Check HTTP status code
  req-time   <url> [curl_options]                                      - Measure response time"

  echo -e "$help_text"
}

alias req-help='_request_aliases_req_help' # Show help for request aliases