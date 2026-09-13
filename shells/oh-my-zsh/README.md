# Oh My Zsh Configuration

This directory contains configuration files, custom components, and utility scripts for Oh My Zsh, a framework for managing Zsh configuration.

[![License](https://img.shields.io/badge/License-MIT-blue.svg)](../../LICENSE)
[![Last Commit](https://img.shields.io/github/last-commit/funnyzak/dotfiles)](https://github.com/funnyzak/dotfiles/commits/main)

## Overview

The Oh My Zsh configuration is organized into the following categories:

- [Oh My Zsh Configuration](#oh-my-zsh-configuration)
  - [Overview](#overview)
  - [Custom Components](#custom-components)
    - [Aliases](#aliases)
    - [Functions](#functions)
    - [Plugins](#plugins)
    - [Themes](#themes)
  - [Template Files](#template-files)
  - [Utility Scripts](#utility-scripts)
    - [Oh My Zsh Installer](#oh-my-zsh-installer)
    - [Aliases Installer](#aliases-installer)
    - [Alias Regression Checks](#alias-regression-checks)
  - [Usage](#usage)

## Custom Components

### Aliases

The `custom/aliases/` directory contains a collection of alias files for various tasks and tools:

- `archive_aliases.zsh`: Shortcuts for compression and extraction operations
- `brew_aliases.zsh`: Homebrew-related command aliases
- `gniwt_aliases.zsh`: Safe `gniwt-*` wrappers for GeminiWatermarkTool with file, multi-file, and directory workflows
- `text_aliases.zsh`: Unified `txt-*` aliases for deduplication, case conversion, line numbering, whitespace cleanup, EOL normalization, and quick text statistics
- `security_aliases.zsh`: Defensive external server checks for reverse IP discovery, bounded TCP scans, exposed DNS, TLS certificates, and HTTP security headers
- `videodl_aliases.zsh`: Unified `vdl-*` aliases for `videodl`, including presets, dependency checks, single-link share-text extraction, media-aware inspection via `vdl-url`, batch resource inspection via `vdl-url-batch`, batch helpers that extract URLs from mixed text lines, default related-cover downloads for `vdl*` download aliases, and fallback cover detection for aggregator-style responses such as SnapAny image media entries
- `vps_aliases.zsh`: Linux VPS helpers for NodeQuality, YABS, Alibaba Cloud ossutil installation, vps-audit, and quick server inspection
- `upload_aliases.zsh`: File upload helpers, including `upload-catbox`, `upload-litterbox`, `upload-freeimage`, and `upload-imgloc` for public file/image hosting

Follow the [Zshrc Aliases Development Guide](../../docs/ZSHRC_ALIASES_GUIDE.md) for concise wrappers, shared workflows, and compatibility checks.

To add new aliases, create a `.zsh` file in the `~/.oh-my-zsh/custom/aliases/` directory and add it to the `install_omz_aliases.sh` script for management.

Run `aliases-help` to list installed categories, `aliases-help docker` to show commands in matching categories, or `aliases-help -v docker` to include file paths. Discovery includes symbolic links. After editing, use `aliases-reload docker` for one category, `aliases-reload docker calc` for several, or `aliases-reload` for all installed alias files in the current shell. These commands use `$ZSH_CUSTOM/aliases`, falling back to `${ZSH:-$HOME/.oh-my-zsh}/custom/aliases`.

`cs [arguments...]` downloads a command cheatsheet with Gitee-to-GitHub fallback; `cs2 [arguments...]` uses GitHub directly. Both forward arguments and clean up their temporary download. Set `REPO_BRANCH` to select a cheatsheet branch (default: `main`).

Related operations now share concise entrypoints; existing shortcut names remain available:

| Command | Usage |
| --- | --- |
| `ado-convert` | `ado-convert <mp3\|wav\|ogg> <audio_file> [bitrate\|sample_rate\|quality]` |
| `img-join` | `img-join <horizontal\|vertical> <output_file> <image1> <image2> [more_images...]` |
| `bria-edit` | `bria-edit <remove-bg\|blur-bg\|erase-fg\|crop> <image_path_or_url> [output_path]` |
| `req-send` | `req-send <GET\|POST\|PUT\|DELETE\|PATCH\|HEAD> <url> [json_data] [curl_options...]` |
| `domain-dns` | `domain-dns <domain> [record_type:ALL]` |
| `nc-listen` | `nc-listen <port> [--udp] [--verbose]` |
| `mvn-build` | `mvn-build <clean\|compile\|package\|install\|deploy\|verify\|clean-install\|clean-package> [directory:.] [skip_tests:false]` |
| `brew-manage` | `brew-manage <install\|uninstall\|search\|info\|list\|upgrade\|cleanup> [arguments...]` |
| `du-depth` | `du-depth <depth> [directory:.] [--sort]` |
| `tree-depth` | `tree-depth <depth> [directory:.]` |
| `calc-hash` | `calc-hash <md5\|sha1\|sha256\|sha512> <file> [...]` |
| `calc-base-convert` | `calc-base-convert <number> <from_base:2-36> <to_base:2-36>` |
| `dcompose` | `dcompose <compose_command> [native_options...]` |
| `web-json-check` | `web-json-check [json]` or `cat input.json \| web-json-check` |

`req-send` requires JSON data for POST, PUT, and PATCH; GET, DELETE, and HEAD forward the remaining arguments directly to curl. To sort sizes in the current directory, use `du-depth 2 --sort`; an explicit directory goes before `--sort`.

Calculator arithmetic requires `bc`; base conversion requires `python3` and accepts non-negative integers. Run `calc-help` for percentage modes, temperature conversion, and the existing base-conversion shortcuts.

`web-json-check` succeeds only for one valid JSON value. JSON formatting and encoding helpers accept arguments or stdin; Base64 and URL encoding preserve trailing newlines from piped input. `md-convert` supports `--` before filenames beginning with a dash, `-q` for quiet progress, and `-e` for converter diagnostics on stderr. A failed conversion preserves existing Markdown output. Directory and symbolic-link output targets are rejected, leaving links and their targets unchanged.

On macOS, `mac-brew-list --casks --versions` forwards native list options after the group selector; no arguments list both formulae and casks. Package setup commands continue through their package lists but return nonzero if any installation fails. `mac-brew-update` stops at the first failed maintenance step.

Docker Compose shortcuts use native configuration discovery, including `compose.yaml`, `COMPOSE_FILE`, and parent directories. `dbash`/`dcbash` fall back from Bash to sh only when no command is specified; explicit commands and their arguments execute once. `dbuild <Dockerfile> <image:tag> [build-options...]` forwards additional build options. Application launch shortcuts support `--help`/`-h`; some launch with defaults when called without arguments. Run `dkr-help` for the command index.

`dinstall` executes the installer only after a successful download. `dchangedir` requires Linux root access, systemd, and `jq`; `dchangedir --info` only reads the current data root. Configuration updates preserve other JSON keys and reject symbolic-link configuration files.

`img-join` and its horizontal/vertical shortcuts fail if any input image is invalid, so an incomplete image set is not silently accepted. `fs-big` and `fs-small` scan once and show matching files without the previous repeated directory-summary scans.

`ado-dir-to-mp3`, `ado-batch-volume`, and `vdo-compress-dir` continue through remaining files after a processing failure, then return the first failure status. `img-info` and `img-metadata` accept multiple image paths and support both ImageMagick 7 and the ImageMagick 6 `identify` command.

`security_aliases.zsh` is included in the default alias installation. Run `security-help` after installation for the full command reference.

Security commands:

- `sec-reverse-ip`: Find passive domains for an IPv4 address and verify current A records
- `sec-port-scan`: Run a bounded TCP scan; requires `--authorized`
- `sec-dns-check`: Check exposed recursive, synthetic, or Fake-IP DNS; requires `--authorized`
- `sec-tls-check`: Inspect certificates, OCSP stapling, TLS 1.2, and TLS 1.3
- `sec-http-check`: Inspect HTTP redirects, HTTPS verification, and security headers
- `sec-server-scan`: Run the combined external assessment; requires `--authorized`
- `security-help`: Show commands, examples, defaults, and safety notes

The commands use `curl`, `dig`, `nmap`, and `openssl` when needed. `whois` is optional for the combined assessment. Set `DOTFILES_SECURITY_SCAN_ACK=1` only for routine targets you are authorized to scan. `sec-reverse-ip` sends the queried IP to HackerTarget by default; set `SECURITY_REVERSE_IP_URL` to an HTTPS-compatible provider if required. These commands perform external checks only and do not inspect system patches, accounts, application code, cloud security groups, or authenticated routes.

### Functions

The `custom/custom_functions.zsh` file contains utility functions for common tasks:

- Command existence checking: `command_exists()`
- URL detection: `detect_best_url()`
- Date and time formatting: `current_datetime()`
- Directory operations: `rmdir_if_empty()`
- Git operations: `git_current_branch()`
- Platform detection: `is_wsl()`, `is_mac()`
- JSON formatting: `pretty_json()`
- Network utilities: `get_ip_address()`
- String manipulation: `string_contains()`, `extract_filename()`

### Plugins

The `custom/plugins/` directory contains additional plugins beyond the standard Oh My Zsh collection. Add your custom plugins here to extend Oh My Zsh functionality.

### Themes

The `custom/themes/` directory contains personalized themes for Oh My Zsh. Add your custom themes here to customize the appearance of your shell.

## Template Files

The `zshrc.zsh-template` file is a comprehensive template for the `.zshrc` configuration file. It includes pre-configured plugins, themes, and settings.

To install the template remotely:

```bash
curl -fsSL https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/zshrc.zsh-template -o ~/.zshrc
```

## Utility Scripts

### Oh My Zsh Installer

The `tools/install_omz.sh` script is a versatile tool for installing, updating, or uninstalling Oh My Zsh.

**Features**:
- Multiple installation modes and configuration options
- Automatic backup of existing configurations
- Options for forced reinstallation and shell switching
- Support for custom repository URLs and configuration files

**Usage Examples**:
```bash
# Basic installation
./install_omz.sh

# Non-interactive installation
./install_omz.sh --yes

# Force reinstallation
./install_omz.sh --force

# Update Oh My Zsh only
./install_omz.sh --update

# Uninstall Oh My Zsh
./install_omz.sh --uninstall
```

**Remote Execution**:
```bash
# Basic remote installation
curl -fsSL https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/tools/install_omz.sh -o _install_omz.sh && chmod +x _install_omz.sh && ./_install_omz.sh --force

```

**Environment Variables**:
```bash
# Use custom repository URL
OMZ_REPO_URL=https://github.com/ohmyzsh/ohmyzsh.git ./install_omz.sh

# Specify zshrc template branch
OMZ_ZSHRC_BRANCH=develop ./install_omz.sh

# Specify custom zshrc template URL
OMZ_ZSHRC_URL=https://example.com/my-zshrc.template ./install_omz.sh

# Custom installation directory
OMZ_INSTALL_DIR=~/custom-omz ./install_omz.sh
```

**Options**:
- `-y, --yes`: Skip all confirmation prompts
- `-s, --switch`: Automatically switch default shell to zsh
- `-f, --force`: Force reinstallation
- `-u, --update`: Update Oh My Zsh only
- `-r, --uninstall`: Uninstall Oh My Zsh
- `-h, --help`: Display help information

### Aliases Installer

The `tools/install_omz_aliases.sh` script is a tool for downloading Oh My Zsh alias files from remote repositories.

**Features**:
- Download specific alias files or default collections
- Support for custom download directories and repository URLs
- Options for overwriting existing files
- Automatic detection of the best URL source (with China acceleration support)
- Per-file source fallback: each file is tried against all configured sources in order, so a single inaccessible source does not block remaining files
- Content validity check: downloaded content must begin with `# Description:` on the first line; invalid or error responses (e.g. HTTP 451) are discarded and retried from the next source

**Usage Examples**:
```bash
# Install all default alias files
./install_omz_aliases.sh

# Install specific alias files
./install_omz_aliases.sh git_aliases.zsh help_aliases.zsh

# Use custom URL
./install_omz_aliases.sh --url https://example.com/aliases/

# Set custom default list
./install_omz_aliases.sh --default-list "git_aliases.zsh,help_aliases.zsh"

# Force install to specific directory
./install_omz_aliases.sh --directory ~/custom_aliases --force
```

**Remote Execution**:
```bash
# Download all alias files
curl -fsSL https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/tools/install_omz_aliases.sh | bash -s -- --force --url https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/custom/aliases/

# Download specific alias files
curl -fsSL https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/tools/install_omz_aliases.sh | bash -s -- git_aliases.zsh system_aliases.zsh
```

**Options**:
- `-h, --help`: Display help information
- `-d, --directory DIR`: Specify download directory (default: $ZSH/custom/aliases/)
- `-n, --no-overwrite`: Do not overwrite existing files
- `-v, --verbose`: Enable verbose output
- `-f, --force`: Force download even if directory doesn't exist
- `-u, --url URL`: Specify custom repository URL
- `-s, --default-list LIST`: Custom default alias list (comma-separated)

### Alias Validation

Use syntax checks, clean-shell loading, and direct command checks as described in the [validation guide](../../docs/ZSHRC_ALIASES_GUIDE.md#compatibility-and-validation).

## Usage

To use the Oh My Zsh configuration:

1. Install Oh My Zsh using the provided installer script:
   ```bash
   ./tools/install_omz.sh
   ```

2. Copy or download the zshrc template to your home directory:
   ```bash
   curl -fsSL https://cdn.jsdelivr.net/gh/funnyzak/dotfiles@main/shells/oh-my-zsh/zshrc.zsh-template -o ~/.zshrc
   ```

3. Install desired aliases using the aliases installer script:
   ```bash
   ./tools/install_omz_aliases.sh
   ```

4. Customize your configuration by adding or modifying files in the `custom/` directory.
