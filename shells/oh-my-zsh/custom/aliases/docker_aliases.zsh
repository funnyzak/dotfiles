# Description: Docker container, image, network and Compose shortcuts.

_docker_aliases_compose() {
  if command -v docker-compose >/dev/null 2>&1; then
    docker-compose "$@"
  else
    docker compose "$@"
  fi
}

# Preserve row filtering while keeping Docker failures visible.
_docker_aliases_list() (
  set -o pipefail
  local kind="$1" filter="${2:-}"
  local -a args
  case "$kind" in
    containers) args=(ps -a) ;;
    images) args=(images) ;;
    networks) args=(network ls) ;;
    volumes) args=(volume ls) ;;
    health) args=(ps --format 'table {{.Names}}\t{{.Status}}') ;;
  esac
  if [[ -n "$filter" ]]; then
    docker "${args[@]}" | grep -- "$filter"
  else
    docker "${args[@]}"
  fi
)

alias dps='_docker_aliases_list containers' # List all containers, optionally filter rows
alias dimages='_docker_aliases_list images' # List images, optionally filter rows
alias dnet='_docker_aliases_list networks' # List networks, optionally filter rows
alias dvol='_docker_aliases_list volumes' # List volumes, optionally filter rows
alias dhealth='_docker_aliases_list health' # Show health of running containers
alias dspa='docker ps -a' # List all containers, including stopped ones
alias dpsa='docker ps -a' # List all containers, including stopped ones
alias dstoped='docker ps -f status=exited' # List stopped containers
alias dstop='docker stop' # Stop specified containers
alias dstart='docker start' # Start specified containers
alias drm='docker rm' # Remove specified containers
alias drst='docker restart' # Restart specified containers
alias drmi='docker rmi' # Remove specified images
alias dren='docker rename' # Rename a container
alias dpl='docker pull' # Pull an image
alias dtag='docker tag' # Tag an image
alias dpush='docker push' # Push an image
alias dexec='docker exec -it' # Execute a command in a container
alias dcp='docker cp' # Copy between a local path and container:path
alias dcpl='docker cp' # Copy between a container:path and local path
alias dbuildx='docker buildx' # Run BuildX commands with native options
alias dlint='hadolint' # Lint a Dockerfile
alias dclean-vol='docker volume prune -f' # Remove unused volumes

_docker_aliases_watch() {
  watch -n "${1:-1}" 'docker ps -a'
}

alias watchdps='_docker_aliases_watch' # Monitor container status at an optional interval

_docker_aliases_all_containers() {
  local action="$1" output container confirm
  shift
  local -a ids=() query=(ps -q)
  if [[ "$action" == rm ]]; then
    if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --force && "$1" != -f ) ]]; then
      echo 'Usage: drmq [--force|-f]' >&2
      return 1
    fi
    query=(ps -aq)
  fi
  output=$(docker "${query[@]}") || return
  if [[ -z "$output" ]]; then
    echo 'No matching containers'
    return 0
  fi
  while IFS= read -r container; do
    ids+=("$container")
  done <<< "$output"
  if [[ "$action" == rm ]]; then
    if [[ $# -eq 0 ]]; then
      printf 'Remove all %s containers? (y/n): ' "${#ids[@]}"
      IFS= read -r confirm || return 1
      [[ "$confirm" == y || "$confirm" == Y ]] || return 0
    fi
    docker rm -f "${ids[@]}"
  else
    docker stop "${ids[@]}"
  fi
}

alias dstopall='_docker_aliases_all_containers stop' # Stop all running containers
alias drmq='_docker_aliases_all_containers rm' # Remove all containers, with confirmation unless --force

_docker_aliases_stop_remove() {
  docker stop "$@" && docker rm "$@"
}

alias dsrm='_docker_aliases_stop_remove' # Stop and then remove specified containers

_docker_aliases_logs() {
  if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo 'Usage: dlogs <container> [lines=300]' >&2
    return 1
  fi
  docker logs -f -t --tail "${2:-300}" "$1"
}

alias dlogs='_docker_aliases_logs' # Follow container logs, defaulting to 300 lines

_docker_aliases_shell() {
  local mode="$1"
  shift
  if [[ $# -eq 0 ]]; then
    echo 'Usage: dbash|dcbash <container-or-service> [command [args...]]' >&2
    return 1
  fi
  local -a exec_args=(docker exec -it)
  [[ "$mode" == compose ]] && exec_args=(_docker_aliases_compose exec)
  if [[ $# -gt 1 ]]; then
    "${exec_args[@]}" "$@"
  else
    "${exec_args[@]}" "$1" bash 2>/dev/null || "${exec_args[@]}" "$1" sh
  fi
}

alias dbash='_docker_aliases_shell docker' # Open bash, falling back to sh; explicit commands run once
alias dcbash='_docker_aliases_shell compose' # Open a Compose service shell or execute a command

# Compose discovers configuration files itself, including COMPOSE_FILE and parent directories.
alias dcompose='_docker_aliases_compose' # Run Compose with native commands and options
alias dcupd='_docker_aliases_compose up -d' # Start Compose services in the background
alias dcdown='_docker_aliases_compose down' # Stop and remove a Compose project
alias dcrestart='_docker_aliases_compose restart' # Restart Compose services
alias dcps='_docker_aliases_compose ps' # Show Compose service status
alias dce='_docker_aliases_compose exec' # Execute a command in a Compose service
alias dcr='_docker_aliases_compose run' # Run a one-off Compose service
alias dcpse='_docker_aliases_compose pause' # Pause Compose services
alias dcupse='_docker_aliases_compose unpause' # Unpause Compose services
alias dctop='_docker_aliases_compose top' # Show Compose container processes
alias dcstop='_docker_aliases_compose stop' # Stop Compose services

_docker_aliases_compose_stop_remove() {
  _docker_aliases_compose stop "$@" && _docker_aliases_compose rm -f "$@"
}

alias dcsrm='_docker_aliases_compose_stop_remove' # Stop and remove Compose service containers

_docker_aliases_compose_logs() {
  if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo 'Usage: dclogs <service> [lines=300]' >&2
    return 1
  fi
  _docker_aliases_compose logs -f -t --tail "${2:-300}" "$1"
}

alias dclogs='_docker_aliases_compose_logs' # Follow Compose service logs

_docker_aliases_compose_validate() {
  if [[ $# -eq 0 ]]; then
    _docker_aliases_compose config
  else
    _docker_aliases_compose -f "$1" config
  fi
}

alias dcval='_docker_aliases_compose_validate' # Validate the discovered Compose config or a specified file

_docker_aliases_stats() {
  local output container
  local format='table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}\t{{.BlockIO}}\t{{.PIDs}}'
  local -a ids=()
  if [[ -n "${1:-}" ]]; then
    output=$(docker ps -q --filter "name=$1") || return
    if [[ -z "$output" ]]; then
      echo "Error: No running containers match $1" >&2
      return 1
    fi
    while IFS= read -r container; do
      ids+=("$container")
    done <<< "$output"
  fi
  docker stats --format "$format" "${ids[@]}"
}

alias dstat='_docker_aliases_stats' # Show resource statistics, optionally filter container names

_docker_aliases_prune() {
  local all=0 volumes=0
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --all|-a) all=1 ;;
      --volumes|-v) volumes=1 ;;
      *) echo 'Usage: dprune [--all|-a] [--volumes|-v]' >&2; return 1 ;;
    esac
    shift
  done
  if [[ "$all" -eq 1 ]]; then
    docker system prune -f || return
  else
    docker container prune -f && docker image prune -f || return
  fi
  if [[ "$volumes" -eq 1 ]]; then
    docker volume prune -f || return
  fi
}

alias dprune='_docker_aliases_prune' # Clean unused resources; --all includes networks and build cache

_docker_aliases_inspect() {
  if [[ $# -lt 2 ]]; then
    echo 'Usage: dinspect <container|image|network|volume> <name-or-id> [...]' >&2
    return 1
  fi
  local kind="${1%s}"
  shift
  case "$kind" in
    container|image|network|volume) docker "$kind" inspect "$@" ;;
    *) echo "Error: Unknown resource type: $kind" >&2; return 1 ;;
  esac
}

alias dinspect='_docker_aliases_inspect' # Inspect one or more Docker resources

_docker_aliases_system() {
  local mode="${1:-info}"
  [[ $# -eq 0 ]] || shift
  case "$mode" in
    info) docker system info "$@" ;;
    df) docker system df -v "$@" ;;
    events) docker events "$@" ;;
    *) echo 'Usage: dsystem [info|df|events] [options]' >&2; return 1 ;;
  esac
}

alias dsystem='_docker_aliases_system' # Show system info, disk usage or events

_docker_aliases_clean_images() {
  case "${1:-}" in
    '') docker image prune -f ;;
    --all|-a) docker image prune -a -f ;;
    *) echo 'Usage: dclean-img [--all|-a]' >&2; return 1 ;;
  esac
}

alias dclean-img='_docker_aliases_clean_images' # Remove dangling images or all unused images
alias dip='docker inspect --format='\''{{range $network, $settings := .NetworkSettings.Networks}}{{printf "%s: %s\n" $network $settings.IPAddress}}{{end}}'\''' # Show each container network and IP address

# Docker installation and data migration require Linux root access.
_docker_aliases_dinstall() (
  local answer mirror_type mirror_name='Docker default' installer
  local -a mirror_args=()
  if command -v docker >/dev/null 2>&1; then
    docker --version || return
    printf 'Do you want to reinstall Docker? (y/n): '
    IFS= read -r answer || return 1
    [[ "$answer" == y || "$answer" == Y ]] || return 0
  fi
  if [[ "$(uname)" == Darwin ]]; then
    echo 'Install Docker Desktop on macOS: brew install --cask docker'
    return 0
  fi
  if [[ "$(id -u)" -ne 0 ]]; then
    echo 'Error: Docker installation requires root privileges.' >&2
    return 1
  fi
  if [[ "${1:-}" == --mirror=* ]]; then
    mirror_type="${1#--mirror=}"
  else
    printf 'Download mirror: 1) Default 2) Aliyun 3) Tencent 4) USTC [1-4]: '
    IFS= read -r answer || return 1
    case "$answer" in
      2) mirror_type=aliyun ;;
      3) mirror_type=tencent ;;
      4) mirror_type=ustc ;;
    esac
  fi
  case "$mirror_type" in
    aliyun) mirror_type=Aliyun ;;
    tencent) mirror_type=Tencent ;;
    ustc) mirror_type=USTC ;;
  esac
  if [[ -n "$mirror_type" ]]; then
    mirror_args=(--mirror "$mirror_type")
    mirror_name="$mirror_type mirror"
  fi
  if ! command -v curl >/dev/null 2>&1; then
    if command -v apt-get >/dev/null 2>&1; then
      apt-get update && apt-get install -y curl || return
    elif command -v yum >/dev/null 2>&1; then
      yum install -y curl || return
    elif command -v dnf >/dev/null 2>&1; then
      dnf install -y curl || return
    else
      echo 'Error: Install curl before running dinstall.' >&2
      return 1
    fi
  fi
  installer=$(mktemp) || return
  trap 'rm -f -- "$installer"' EXIT
  echo "Installing Docker using $mirror_name..."
  curl -fsSL https://get.docker.com -o "$installer" || return
  bash "$installer" "${mirror_args[@]}" || return
  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable docker && systemctl start docker || return
  fi
  docker --version || return
  echo "To run Docker without sudo: sudo usermod -aG docker $USER"
)

alias dinstall='_docker_aliases_dinstall' # Install Docker on Linux, optionally selecting a package mirror

# Write validated JSON atomically; reuse the same path for forward changes and rollback.
_docker_aliases_write_data_root() (
  local daemon_json="$1" new_root="$2" temp_file
  if [[ -L "$daemon_json" || ! -f "$daemon_json" ]]; then
    echo 'Error: Docker configuration must be a regular file, not a symbolic link.' >&2
    return 1
  fi
  temp_file=$(mktemp "${daemon_json}.XXXXXX") || return
  trap 'rm -f -- "$temp_file"' EXIT
  cp -p -- "$daemon_json" "$temp_file" || return
  jq --arg dir "$new_root" '. + {"data-root": $dir}' "$daemon_json" > "$temp_file" || return
  mv -- "$temp_file" "$daemon_json"
)

_docker_aliases_dchangedir() {
  local current_dir new_dir='' non_interactive=0 answer arg new_current_dir result
  local daemon_json="/etc/docker/daemon.json"
  if ! command -v docker >/dev/null 2>&1; then
    echo 'Error: Docker is not installed.' >&2
    return 1
  fi
  if [[ "${1:-}" == --info ]]; then
    docker info --format '{{.DockerRootDir}}'
    return
  fi
  if [[ "$(id -u)" -ne 0 ]]; then
    echo 'Error: Changing the Docker data directory requires root privileges.' >&2
    return 1
  fi
  if ! command -v systemctl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
    echo 'Error: dchangedir requires systemctl and jq.' >&2
    return 1
  fi
  current_dir=$(docker info --format '{{.DockerRootDir}}') || return
  echo "Current Docker data directory: $current_dir"
  for arg in "$@"; do
    if [[ "$arg" == --non-interactive ]]; then
      non_interactive=1
    elif [[ "$arg" != --info ]]; then
      new_dir="$arg"
    fi
  done
  if [[ -z "$new_dir" && "$non_interactive" -eq 0 ]]; then
    printf 'Enter new Docker data directory path: '
    IFS= read -r new_dir || return 1
  fi
  if [[ -z "$new_dir" ]]; then
    echo 'Error: No directory path provided.' >&2
    return 1
  fi
  if [[ "$new_dir" == '~'* ]]; then
    new_dir="$HOME${new_dir#\~}"
  fi
  if [[ ! -d "$new_dir" ]]; then
    if [[ "$non_interactive" -eq 0 ]]; then
      printf 'Directory %s does not exist. Create it? (y/n): ' "$new_dir"
      IFS= read -r answer || return 1
      [[ "$answer" == y || "$answer" == Y ]] || return 0
    fi
    mkdir -p -- "$new_dir" || return
  fi
  if [[ ! -e "$daemon_json" && ! -L "$daemon_json" ]]; then
    mkdir -p -- "$(dirname -- "$daemon_json")" || return
    printf '{}\n' > "$daemon_json" || return
  fi
  _docker_aliases_write_data_root "$daemon_json" "$new_dir" || return
  if systemctl stop docker; then
    :
  else
    result=$?
    _docker_aliases_write_data_root "$daemon_json" "$current_dir" || return
    return "$result"
  fi
  if [[ -d "$current_dir" && "$current_dir" != "$new_dir" && "$non_interactive" -eq 0 ]]; then
    printf 'Migrate existing Docker data to the new directory? (y/n): '
    if IFS= read -r answer; then
      :
    else
      _docker_aliases_write_data_root "$daemon_json" "$current_dir" && systemctl start docker || return
      return 1
    fi
    if [[ "$answer" == y || "$answer" == Y ]]; then
      if rsync -aqxP "$current_dir/" "$new_dir/"; then
        :
      else
        result=$?
        echo 'Error: Data migration failed; restoring the previous data root.' >&2
        _docker_aliases_write_data_root "$daemon_json" "$current_dir" && systemctl start docker || return
        return "$result"
      fi
    fi
  fi
  systemctl start docker || return
  sleep 2
  new_current_dir=$(docker info --format '{{.DockerRootDir}}') || return
  if [[ "$new_current_dir" != "$new_dir" ]]; then
    echo "Error: Docker still reports data directory: $new_current_dir" >&2
    return 1
  fi
  echo "Docker data directory changed to: $new_dir"
}

alias dchangedir='_docker_aliases_dchangedir' # Change the Docker data root using jq; --info only reads it

_docker_aliases_build() {
  if [[ $# -lt 2 ]]; then
    echo 'Usage: dbuild <Dockerfile> <image:tag> [build-options...]' >&2
    return 1
  fi
  local dockerfile="$1" image="$2"
  shift 2
  if [[ ! -f "$dockerfile" ]]; then
    echo "Error: Dockerfile not found: $dockerfile" >&2
    return 1
  fi
  docker build "$@" -t "$image" -f "$dockerfile" "$(dirname -- "$dockerfile")"
}

alias dbuild='_docker_aliases_build' # Build an image from a Dockerfile with optional native build flags

_docker_aliases_tail() {
  if [[ $# -eq 0 ]]; then
    echo 'Usage: dtail <container> [...]' >&2
    return 1
  fi
  local container quoted
  local -a args=()
  if command -v docker-tail >/dev/null 2>&1; then
    for container in "$@"; do args+=("--name=$container"); done
    docker-tail "${args[@]}"
  elif command -v multitail >/dev/null 2>&1; then
    for container in "$@"; do
      printf -v quoted '%q' "$container"
      args+=(-l "docker logs -f --tail=10 $quoted")
    done
    multitail "${args[@]}"
  else
    echo 'Error: Install docker-tail or multitail to follow multiple containers.' >&2
    return 1
  fi
}

alias dtail='_docker_aliases_tail' # Follow logs from multiple containers using docker-tail or multitail

_docker_aliases_network_link() {
  local action="$1"
  shift
  if [[ $# -ne 2 ]]; then
    echo 'Usage: dnetconnect|dnetdisconnect <container> <network>' >&2
    return 1
  fi
  docker network "$action" "$2" "$1"
}

alias dnetconnect='_docker_aliases_network_link connect' # Connect a container to a network
alias dnetdisconnect='_docker_aliases_network_link disconnect' # Disconnect a container from a network

_docker_aliases_network_create() {
  if [[ $# -lt 1 || $# -gt 2 || ( $# -eq 2 && "$2" != --driver=* ) ]]; then
    echo 'Usage: dnetcreate <network> [--driver=bridge]' >&2
    return 1
  fi
  local driver="${2:---driver=bridge}"
  docker network create --driver "${driver#--driver=}" "$1"
}

alias dnetcreate='_docker_aliases_network_create' # Create a network, using the bridge driver by default

_docker_aliases_help() {
  cat <<'HELP'
Docker aliases:
  dps [filter]                List all containers; dspa/dpsa are unfiltered
  dstoped                     List stopped containers
  watchdps [seconds=1]         Monitor container status
  dstart/dstop/drst <name...>  Start, stop or restart containers
  drm/drmi <name...>           Remove containers or images
  dstopall                    Stop all running containers
  drmq [--force]              Remove all containers; prompts by default
  dsrm <name...>              Stop and then remove containers
  dlogs <name> [lines=300]     Follow logs
  dbash <name> [cmd [args...]] Open a shell or execute a command
  dexec <name> <cmd> [args...] Execute a container command
  dcp/dcpl <source> <dest>    Copy files (one side is container:path)
  dstat/dhealth [filter]      Show resource usage or health
  dimages/dnet/dvol [filter]  List images, networks or volumes
  dinspect <type> <name...>   Inspect container/image/network/volume
  dip <name>                  Show container network IP addresses
  dpl/dpush <image>           Pull or push an image
  dtag <source> <target>      Tag an image
  dbuild <file> <tag> [opts]  Build an image
  dbuildx <command> [opts]    Run BuildX
  dnetconnect/dnetdisconnect <container> <network>
  dnetcreate <network> [--driver=bridge]
  dsystem [info|df|events] [options]
  dprune [--all] [--volumes]  Clean unused Docker resources
  dclean-img [--all]          Prune dangling or all unused images
  dclean-vol                  Prune unused volumes
Compose:
  dcompose <command> [opts]   Run Compose with native options
  dcupd/dcdown/dcrestart/dcps/dcstop [services or options]
  dcsrm/dcpse/dcupse/dctop [services]
  dclogs <service> [lines]    Follow service logs
  dcbash <service> [cmd...]   Open a service shell or run a command
  dce/dcr <service> [cmd...]  Execute in or run a service
  dcval [file]                Validate discovered config or a specified file
Use native Docker/Compose --help for transparent command options.
HELP
}

alias docker_help='_docker_aliases_help' # Show Docker alias usage
alias dkr-help='_docker_aliases_help' # Show Docker alias usage
