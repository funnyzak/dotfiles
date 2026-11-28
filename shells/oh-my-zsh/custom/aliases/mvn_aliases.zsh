# Description: Maven related aliases for common build, test, dependency management and project operations.

# Helper functions
# ---------------

# Helper function to check if mvn is installed
_mvn_check_installed() {
  if ! command -v mvn >/dev/null 2>&1; then
    echo >&2 "Error: Maven is not installed. Please install it first."
    return 1
  fi
  return 0
}

# Helper function to display error message
_mvn_error() {
  echo >&2 "Error: $1"
  return 1
}

# Run one or more Maven goals in a project without changing the caller directory.
_mvn_aliases_run() {
  local mvn_dir="$1"
  shift
  _mvn_check_installed || return 1
  if [ ! -f "$mvn_dir/pom.xml" ]; then
    _mvn_error "No pom.xml found in directory: $mvn_dir"
    return 1
  fi
  (cd -- "$mvn_dir" && mvn "$@")
}

_mvn_aliases_build() {
  local action="${1:-}"
  [ $# -eq 0 ] || shift
  if [ -z "$action" ] || [ "$action" = "--help" ] || [ "$action" = "-h" ] || [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-build <clean|compile|package|install|deploy|verify|clean-install|clean-package> [directory:.] [skip_tests:false]"
    return 0
  fi
  local mvn_dir="${1:-.}"
  local -a goals
  case "$action" in
    clean|compile|package|install|deploy|verify) goals=("$action") ;;
    clean-install|clean-package) goals=(clean "${action#clean-}") ;;
    *) _mvn_error "Unknown build action: $action"; return 1 ;;
  esac
  [ "${2:-false}" != "true" ] || goals+=(-DskipTests)
  _mvn_aliases_run "$mvn_dir" "${goals[@]}"
}

alias mvn-build='_mvn_aliases_build' # Run a Maven lifecycle action

# Basic Build Commands
# -------------------

_mvn_aliases_mvn_clean() {
  _mvn_aliases_build clean "$@"
}

alias mvn-clean='_mvn_aliases_mvn_clean' # Clean the Maven project

_mvn_aliases_mvn_compile() {
  _mvn_aliases_build compile "$@"
}

alias mvn-compile='_mvn_aliases_mvn_compile' # Compile the Maven project

_mvn_aliases_mvn_package() {
  _mvn_aliases_build package "$@"
}

alias mvn-package='_mvn_aliases_mvn_package' # Package the Maven project

_mvn_aliases_mvn_install() {
  _mvn_aliases_build install "$@"
}

alias mvn-install='_mvn_aliases_mvn_install' # Install the Maven project to local repository

_mvn_aliases_mvn_deploy() {
  _mvn_aliases_build deploy "$@"
}

alias mvn-deploy='_mvn_aliases_mvn_deploy' # Deploy the Maven project to remote repository

# Lifecycle Commands
# -----------------

_mvn_aliases_mvn_clean_install() {
  _mvn_aliases_build clean-install "$@"
}

alias mvn-clean-install='_mvn_aliases_mvn_clean_install' # Clean and install the Maven project

_mvn_aliases_mvn_clean_package() {
  _mvn_aliases_build clean-package "$@"
}

alias mvn-clean-package='_mvn_aliases_mvn_clean_package' # Clean and package the Maven project

# Test Commands
# ------------

_mvn_aliases_mvn_test() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Run tests for the Maven project."
    echo "Usage: mvn-test [directory_path:.] [test_name]"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  # Set directory path
  local mvn_dir="${1:-.}"
  local test_name="$2"

  # Check if directory exists
  if [ ! -d "$mvn_dir" ]; then
    _mvn_error "Directory does not exist: $mvn_dir"
    return 1
  fi

  # Check if pom.xml exists
  if [ ! -f "$mvn_dir/pom.xml" ]; then
    _mvn_error "No pom.xml found in directory: $mvn_dir"
    return 1
  fi

  echo "Running tests for Maven project in $mvn_dir..."
  if [ -n "$test_name" ]; then
    echo "Running specific test: $test_name"
    (cd "$mvn_dir" && mvn test -Dtest="$test_name")
  else
    (cd "$mvn_dir" && mvn test)
  fi
}

alias mvn-test='_mvn_aliases_mvn_test' # Run tests for the Maven project

_mvn_aliases_mvn_verify() {
  _mvn_aliases_build verify "$@"
}

alias mvn-verify='_mvn_aliases_mvn_verify' # Verify the Maven project

# Dependency Commands
# -----------------

_mvn_aliases_mvn_deps() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-deps [directory:.]"
    return 0
  fi
  _mvn_aliases_run "${1:-.}" dependency:tree
}

alias mvn-deps='_mvn_aliases_mvn_deps' # List dependencies of the Maven project

_mvn_aliases_mvn_deps_analyze() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-deps-analyze [directory:.]"
    return 0
  fi
  _mvn_aliases_run "${1:-.}" dependency:analyze
}

alias mvn-deps-analyze='_mvn_aliases_mvn_deps_analyze' # Analyze dependencies of the Maven project

_mvn_aliases_mvn_deps_resolve() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-deps-resolve [directory:.]"
    return 0
  fi
  _mvn_aliases_run "${1:-.}" dependency:resolve
}

alias mvn-deps-resolve='_mvn_aliases_mvn_deps_resolve' # Resolve dependencies of the Maven project

_mvn_aliases_mvn_deps_purge() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-deps-purge [directory:.]"
    return 0
  fi
  _mvn_aliases_run "${1:-.}" dependency:purge-local-repository
}

alias mvn-deps-purge='_mvn_aliases_mvn_deps_purge' # Purge local repository from dependencies of the Maven project

# Project Commands
# --------------

_mvn_aliases_mvn_create() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Create a new Maven project."
    echo "Usage: mvn-create <group_id> <artifact_id> [version:1.0-SNAPSHOT] [template:maven-archetype-quickstart]"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  # Verify parameters
  if [ $# -lt 2 ]; then
    _mvn_error "Insufficient parameters. Please provide group_id and artifact_id."
    return 1
  fi

  local group_id="$1"
  local artifact_id="$2"
  local version="${3:-1.0-SNAPSHOT}"
  local template="${4:-maven-archetype-quickstart}"

  echo "Creating new Maven project..."
  echo "Group ID: $group_id"
  echo "Artifact ID: $artifact_id"
  echo "Version: $version"
  echo "Template: $template"

  mvn archetype:generate \
    -DgroupId="$group_id" \
    -DartifactId="$artifact_id" \
    -Dversion="$version" \
    -DarchetypeArtifactId="$template" \
    -DinteractiveMode=false

  if [ $? -eq 0 ]; then
    echo "Maven project created successfully: $artifact_id"
  else
    _mvn_error "Failed to create Maven project."
    return 1
  fi
}

alias mvn-create='_mvn_aliases_mvn_create' # Create a new Maven project

_mvn_aliases_mvn_create_web() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-create-web <group_id> <artifact_id> [version:1.0-SNAPSHOT]"
    return 0
  fi
  if [ $# -lt 2 ]; then
    _mvn_error "Please provide group_id and artifact_id."
    return 1
  fi
  _mvn_aliases_mvn_create "$1" "$2" "${3:-1.0-SNAPSHOT}" maven-archetype-webapp
}

alias mvn-create-web='_mvn_aliases_mvn_create_web' # Create a new Maven web project

# Utility Commands
# --------------

_mvn_aliases_mvn_version() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Display Maven version."
    echo "Usage: mvn-version"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  echo "Maven version:"
  mvn --version
}

alias mvn-version='_mvn_aliases_mvn_version' # Display Maven version

_mvn_aliases_mvn_effective_pom() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Usage: mvn-effective-pom [directory:.]"
    return 0
  fi
  _mvn_aliases_run "${1:-.}" help:effective-pom
}

alias mvn-effective-pom='_mvn_aliases_mvn_effective_pom' # Display effective POM for the Maven project

_mvn_aliases_mvn_effective_settings() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Display effective settings for Maven."
    echo "Usage: mvn-effective-settings"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  echo "Displaying effective settings for Maven..."
  mvn help:effective-settings
}

alias mvn-effective-settings='_mvn_aliases_mvn_effective_settings' # Display effective settings for Maven

_mvn_aliases_mvn_clear_cache() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Clear Maven local repository cache."
    echo "Usage: mvn-clear-cache"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  echo "Clearing Maven local repository cache..."
  mvn dependency:purge-local-repository
}

alias mvn-clear-cache='_mvn_aliases_mvn_clear_cache' # Clear Maven local repository cache

# Spring Boot Commands
# ------------------

_mvn_aliases_mvn_spring_run() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Run Spring Boot application."
    echo "Usage: mvn-spring-run [directory_path:.] [profile:default]"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  # Set directory path
  local mvn_dir="${1:-.}"
  local profile="$2"

  # Check if directory exists
  if [ ! -d "$mvn_dir" ]; then
    _mvn_error "Directory does not exist: $mvn_dir"
    return 1
  fi

  # Check if pom.xml exists
  if [ ! -f "$mvn_dir/pom.xml" ]; then
    _mvn_error "No pom.xml found in directory: $mvn_dir"
    return 1
  fi

  echo "Running Spring Boot application in $mvn_dir..."
  if [ -n "$profile" ]; then
    echo "Using profile: $profile"
    (cd "$mvn_dir" && mvn spring-boot:run -Dspring-boot.run.profiles="$profile")
  else
    (cd "$mvn_dir" && mvn spring-boot:run)
  fi
}

alias mvn-spring-run='_mvn_aliases_mvn_spring_run' # Run Spring Boot application

_mvn_aliases_mvn_spring_package() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Package Spring Boot application as executable jar."
    echo "Usage: mvn-spring-package [directory_path:.] [skip_tests:false]"
    return 0
  fi

  # Check if Maven is installed
  _mvn_check_installed || return 1

  # Set directory path
  local mvn_dir="${1:-.}"
  local skip_tests="${2:-false}"

  # Check if directory exists
  if [ ! -d "$mvn_dir" ]; then
    _mvn_error "Directory does not exist: $mvn_dir"
    return 1
  fi

  # Check if pom.xml exists
  if [ ! -f "$mvn_dir/pom.xml" ]; then
    _mvn_error "No pom.xml found in directory: $mvn_dir"
    return 1
  fi

  echo "Packaging Spring Boot application in $mvn_dir as executable jar..."
  if [ "$skip_tests" = "true" ]; then
    echo "Skipping tests..."
    (cd "$mvn_dir" && mvn clean package spring-boot:repackage -DskipTests)
  else
    (cd "$mvn_dir" && mvn clean package spring-boot:repackage)
  fi
}

alias mvn-spring-package='_mvn_aliases_mvn_spring_package' # Package Spring Boot application as executable jar

# Help Command
# -----------

_mvn_aliases_mvn_help() {
  echo "Maven aliases help guide"
  echo "---------------------"
  echo ""
  echo "  mvn-build          - Run a lifecycle action with shared project validation"
  echo "Basic Build Commands:"
  echo "  mvn-clean            - Clean the Maven project"
  echo "  mvn-compile          - Compile the Maven project"
  echo "  mvn-package          - Package the Maven project"
  echo "  mvn-install          - Install the Maven project to local repository"
  echo "  mvn-deploy           - Deploy the Maven project to remote repository"
  echo ""
  echo "Lifecycle Commands:"
  echo "  mvn-clean-install    - Clean and install the Maven project"
  echo "  mvn-clean-package    - Clean and package the Maven project"
  echo ""
  echo "Test Commands:"
  echo "  mvn-test             - Run tests for the Maven project"
  echo "  mvn-verify           - Verify the Maven project"
  echo ""
  echo "Dependency Commands:"
  echo "  mvn-deps             - List dependencies of the Maven project"
  echo "  mvn-deps-analyze     - Analyze dependencies of the Maven project"
  echo "  mvn-deps-resolve     - Resolve dependencies of the Maven project"
  echo "  mvn-deps-purge       - Purge local repository from dependencies"
  echo ""
  echo "Project Commands:"
  echo "  mvn-create           - Create a new Maven project"
  echo "  mvn-create-web       - Create a new Maven web project"
  echo ""
  echo "Utility Commands:"
  echo "  mvn-version          - Display Maven version"
  echo "  mvn-effective-pom    - Display effective POM for the Maven project"
  echo "  mvn-effective-settings - Display effective settings for Maven"
  echo "  mvn-clear-cache      - Clear Maven local repository cache"
  echo ""
  echo "Spring Boot Commands:"
  echo "  mvn-spring-run       - Run Spring Boot application"
  echo "  mvn-spring-package   - Package Spring Boot application as executable jar"
  echo ""
  echo "For detailed help on each command, run it with --help."
}

alias mvn-help='_mvn_aliases_mvn_help' # Display help information for all Maven aliases
