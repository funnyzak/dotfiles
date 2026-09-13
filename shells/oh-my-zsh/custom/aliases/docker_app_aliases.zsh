# Description: Start common Docker applications with configurable ports, data paths and images.

_docker_app_aliases_file_service() {
  local app="$1" target image
  shift
  local -a extra=()
  case "$app" in
    filemanager) target=/var/www/html/data; image=tinyfilemanager/tinyfilemanager:master ;;
    filebrowser) target=/srv; image=filebrowser/filebrowser:latest ;;
  esac
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo "Usage: dapp-$app <path> [port=80] [name] [image]"
    return 0
  fi
  if [[ $# -lt 1 || $# -gt 4 || -z "$1" ]]; then
    echo "Usage: dapp-$app <path> [port=80] [name] [image]" >&2
    return 1
  fi
  if [[ "$app" == filebrowser ]]; then
    local user_id group_id
    user_id=$(id -u) && group_id=$(id -g) || return
    extra=(-e "PUID=$user_id" -e "PGID=$group_id")
  fi
  local name="$app"
  [[ "$app" == filemanager ]] && name=tinyfilemanager
  docker run -d -v "$1:$target" "${extra[@]}" -p "${2:-80}:80" \
    --restart=always --name "${3:-$name}" "${4:-$image}"
}

alias dapp-filemanager='_docker_app_aliases_file_service filemanager' # Start TinyFileManager with a mounted directory
alias dapp-filebrowser='_docker_app_aliases_file_service filebrowser' # Start FileBrowser with a mounted directory

_docker_app_aliases_database() {
  local app="$1" port target password_var image
  shift
  case "$app" in
    mysql) port=3306; target=/var/lib/mysql; password_var=MYSQL_ROOT_PASSWORD; image=mysql:8.0 ;;
    postgres) port=5432; target=/var/lib/postgresql/data; password_var=POSTGRES_PASSWORD; image=postgres:15 ;;
  esac
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo "Usage: dapp-$app <port=$port> <password> <data-dir> [name=$app] [image=$image]"
    return 0
  fi
  if [[ $# -lt 3 || $# -gt 5 || -z "$2" || -z "$3" ]]; then
    echo "Usage: dapp-$app <port=$port> <password> <data-dir> [name] [image]" >&2
    return 1
  fi
  docker run -d -p "${1:-$port}:$port" -e "$password_var=$2" -v "$3:$target" \
    --restart=always --name "${4:-$app}" "${5:-$image}"
}

alias dapp-mysql='_docker_app_aliases_database mysql' # Start MySQL with a password and persistent data
alias dapp-postgres='_docker_app_aliases_database postgres' # Start PostgreSQL with a password and persistent data

_docker_app_aliases_data_service() {
  local app="$1" port target image
  shift
  case "$app" in
    redis) port=6379; target=/data; image=redis:7.0 ;;
    mongodb) port=27017; target=/data/db; image=mongo:6.0 ;;
    alist) port=5244; target=/opt/alist/data; image=xhofe/alist:latest ;;
  esac
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo "Usage: dapp-$app <port=$port> <data-dir> [name=$app] [image=$image]"
    [[ "$app" != redis ]] || echo 'Redis data-dir is optional.'
    return 0
  fi
  if [[ $# -gt 4 || ( "$app" != redis && -z "${2:-}" ) ]]; then
    echo "Usage: dapp-$app <port=$port> <data-dir> [name] [image]" >&2
    return 1
  fi
  local -a mount=()
  [[ -z "${2:-}" ]] || mount=(-v "$2:$target")
  docker run -d -p "${1:-$port}:$port" "${mount[@]}" \
    --restart=always --name "${3:-$app}" "${4:-$image}"
}

alias dapp-redis='_docker_app_aliases_data_service redis' # Start Redis, optionally with persistent data
alias dapp-mongodb='_docker_app_aliases_data_service mongodb' # Start MongoDB with persistent data
alias dapp-alist='_docker_app_aliases_data_service alist' # Start AList with persistent data

_docker_app_aliases_hello() {
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo 'Usage: dapp-hello [name=hello] [image=hello-world:latest]'
    return 0
  fi
  docker run -d --name "${1:-hello}" --restart=on-failure "${2:-hello-world:latest}"
}

alias dapp-hello='_docker_app_aliases_hello' # Start the Hello World container

_docker_app_aliases_phpmyadmin() {
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo 'Usage: dapp-phpmyadmin <db-host> <db-port> <port> [name=phpmyadmin] [image=phpmyadmin:latest]'
    return 0
  fi
  if [[ $# -lt 3 || $# -gt 5 || -z "$1" || -z "$2" || -z "$3" ]]; then
    echo 'Usage: dapp-phpmyadmin <db-host> <db-port> <port> [name] [image]' >&2
    return 1
  fi
  docker run -d -e PMA_ARBITRARY=1 -e "PMA_HOST=$1" -e "PMA_PORT=$2" -p "$3:80" \
    --restart=always --name "${4:-phpmyadmin}" "${5:-phpmyadmin:latest}"
}

alias dapp-phpmyadmin='_docker_app_aliases_phpmyadmin' # Start phpMyAdmin for a specified database server

_docker_app_aliases_metabase() {
  if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    echo 'Usage: dapp-metabase [port=3000] [name=metabase] [image=metabase/metabase:latest]'
    return 0
  fi
  docker run -d -p "${1:-3000}:3000" --restart=always \
    --name "${2:-metabase}" "${3:-metabase/metabase:latest}"
}

alias dapp-metabase='_docker_app_aliases_metabase' # Start the Metabase analytics application

_docker_app_aliases_help() {
  cat <<'HELP'
Docker application aliases:
  dapp-filemanager <path> [port=80] [name] [image]
  dapp-filebrowser <path> [port=80] [name] [image]
  dapp-hello [name=hello] [image=hello-world:latest]
  dapp-phpmyadmin <db-host> <db-port> <port> [name] [image]
  dapp-mysql <port=3306> <password> <data-dir> [name] [image]
  dapp-postgres <port=5432> <password> <data-dir> [name] [image]
  dapp-redis [port=6379] [data-dir] [name] [image]
  dapp-mongodb <port=27017> <data-dir> [name] [image]
  dapp-metabase [port=3000] [name] [image]
  dapp-alist <port=5244> <data-dir> [name] [image]
Use --help on any dapp command to display usage without starting a container.
Pass an empty port argument ('') to use a default before required arguments.
HELP
}

alias dapp-help='_docker_app_aliases_help' # Show Docker application usage
