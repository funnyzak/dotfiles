# Zshrc Aliases Development Guide

Use this guide for [`shells/oh-my-zsh/custom/aliases/`](../shells/oh-my-zsh/custom/aliases/). Keep personal shell commands short, predictable, and easy to maintain. See the [Oh My Zsh README](../shells/oh-my-zsh/README.md) for installation and the [project development guide](../AGENTS.md) for repository workflow.

## Function and Alias Format

Keep simple command substitutions as aliases. Add a wrapper only when argument handling or a workflow requires it:

```bash
alias list-all='ls -lah' # List all files, including hidden files

_filesystem_aliases_make_directory() {
  if [[ $# -ne 1 || -z "$1" ]]; then
    printf '%s\n' 'Usage: make-directory <path>' >&2
    return 1
  fi
  mkdir -p -- "$1" && cd -- "$1"
}

alias make-directory='_filesystem_aliases_make_directory' # Create and enter a directory
```

- Use `_category_aliases_command_name` for new wrappers and file-scoped helpers. Preserve existing helper names when renaming would add churn without value.
- Avoid anonymous function aliases such as `alias name='() { ... }'`; normal wrappers are easier to inspect and work across supported Zsh installations.
- Use 2-space indentation, LF, UTF-8, no trailing spaces, and a final newline.
- Use normal shell quoting: single quotes for literals, double quotes for expansions, and `"$@"` to forward arguments unchanged. Do not add escaped quotes intended for an enclosing alias string.
- Keep variables local and use `snake_case`. Avoid special shell variables such as `path`, `status`, `PATH`, and `HOME`.
- Use concise lowercase public names with hyphens. Keep established public names compatible and avoid new conflicts with system commands.
- Start each file with `# Description: ...`; add a short comment to public aliases for help discovery. Use English for code comments and command output.

## Simplification and Reuse

- Merge functions when they share an operation flow and differ only by a mode, target, or fixed command argument. Keep unrelated workflows separate even when they use the same executable.
- Prefer a small `case` for a few meaningful modes. Do not build a generic dispatcher, callback framework, or option parser for simple command forwarding.
- Retain old public entries as aliases or thin wrappers that delegate to the shared implementation. Preserve defaults, argument forwarding, output, and exit status.
- Extract helpers only for meaningful repeated logic. One-line native commands usually need neither a helper nor a wrapper.
- Put explanations in the guide or a focused help command. Avoid large banners, repeated comments, and long usage blocks on successful calls.

For example, two existing image operations can share one workflow without repeating their validation:

```bash
_image_aliases_resize() {
  local size="$1"
  shift
  if [[ $# -ne 2 ]]; then
    printf '%s\n' 'Usage: image-small|image-large <input> <output>' >&2
    return 1
  fi
  magick "$1" -resize "$size" "$2"
}

alias image-small='_image_aliases_resize 640x640' # Resize to fit 640 pixels
alias image-large='_image_aliases_resize 1920x1920' # Resize to fit 1920 pixels
```

These are illustrative names, not an installed command reference.

## Arguments, Help, and Failures

- Prefer positional arguments and sensible defaults. Add named options only when they make the command easier to use; do not require both short and long forms for every option.
- Validate required inputs and values interpreted by the wrapper. Before reading an option value, check that it exists. Forward native options to the underlying command instead of reimplementing its validation.
- Show usage for missing or invalid wrapper arguments, or on explicit help requests in commands that manage their own options. Do not intercept native `--help` in transparent wrappers or print help on every invocation.
- Keep necessary checks for destructive actions, overwrite collisions, remote execution, authorization boundaries, and unsafe paths. Simplification must preserve existing safeguards.
- Rely on native diagnostics for ordinary command failures. Add dependency checks only when they enable a useful fallback or provide essential installation guidance; avoid repeating them in every thin entrypoint.
- Let the final native command determine the return status. Gate dependent steps with `&&` or an early return. If cleanup or logging follows a command, save and return its status so success messages cannot mask failure.
- Send wrapper errors to stderr and return nonzero. Do not turn every nonzero native status into `1` unless the wrapper deliberately defines that behavior.
- Do not enable global `set -e`, alter shell options, or install persistent traps when sourcing alias files.

## Temporary Resources and Configuration

Use `mktemp` or `mktemp -d`, check creation failures, and clean up on success and failure. Prefer a subshell when an `EXIT` trap is needed, so cleanup does not replace the interactive shell's traps:

```bash
_filesystem_aliases_example_temporary_workflow() (
  local temp_dir
  temp_dir=$(mktemp -d) || return
  trap 'rm -rf -- "$temp_dir"' EXIT
  # Perform the workflow here; preserve its final exit status.
)
```

Document required environment variables and configuration paths near the relevant command. Use descriptive names such as `BRIA_API_KEY`; do not repurpose system variables. Keep resource ownership clear and delete only temporary paths created by the current invocation.

## Compatibility and Validation

Zsh is the target shell. Prefer portable syntax and account for BSD/GNU command differences where the command supports macOS and Linux. Platform-specific commands should remain clearly identified; do not add speculative compatibility branches.

```bash
zsh -n shells/oh-my-zsh/custom/aliases/example_aliases.zsh
# Also check Bash syntax when the file uses the shared Bash/Zsh subset:
bash -n shells/oh-my-zsh/custom/aliases/example_aliases.zsh
```

Load affected files in a clean `zsh -f` session and test representative calls, arguments containing spaces, old entrypoints, and failure statuses. Stub external commands for destructive or network-dependent workflows. Exercise real safe operations where practical. Syntax checks do not prove cross-platform behavior; report which environments were actually tested. Avoid sourcing the user's full interactive configuration just to validate one file.

For normal interactive use, `aliases-help [-v] [category]` lists installed categories or commands in matching categories, including linked alias files. `aliases-reload [category ...]` reloads selected categories, or all installed alias files when omitted. Reloading updates definitions in the current shell; it does not remove commands deleted from a file, so use a fresh shell when verifying removals.

## Command Notes

The [alias directory](../shells/oh-my-zsh/custom/aliases/) is the current file inventory; the [Oh My Zsh README](../shells/oh-my-zsh/README.md#aliases) highlights command groups. Keep detailed notes for behavior that is not obvious from a thin alias.

### URL aliases notes

`url-s-*` commands call the shortening API directly without checking the service homepage first. A service may block homepage access while allowing API requests. `url-check <url>` still explicitly checks whether the supplied URL is accessible.

### Calculator aliases notes

`calc-base-convert <number> <from_base> <to_base>` and the existing `calc-hex`, `calc-bin`, `calc-oct`, and `calc-from-*` shortcuts share conversion through `python3`. Bases range from 2 to 36 and inputs must be non-negative integers. Binary and hexadecimal inputs accept `0b` and `0x` prefixes without regard to case; output digits use `0–9/A–Z`. `calc-hex` retains its `0x` prefix and `calc-oct` its leading zero. Arithmetic, percentage, and temperature calculations use `bc`; `calc-help` lists modes and examples.

### PDF aliases notes

`pdf_aliases.zsh` includes `pdf-wm` for text or image watermarks. It requires `python3` and the `PyMuPDF` Python package for real processing. Keep `--dry-run` side-effect free, preserve transparent image alpha channels, and guard overwrite flows against duplicate output targets in batch runs. Non-ASCII text should render with a CJK-capable font by default, while `--font` can override the font. Shell examples should use straight ASCII quotes because mixed smart and ASCII quotes can leave the shell waiting for a closing quote.

`pdf-from` converts Office and LibreOffice-compatible files to PDF through LibreOffice. `office-to-pdf` is an alias of `pdf-from`, and `pdf-from-batch` uses the same conversion behavior for batch workflows. It requires `soffice` or `libreoffice` in `PATH`.

Default `pdf-from` formats: `doc docx docm xls xlsx xlsm ppt pptx pptm odt ods odp rtf txt csv`.

Common `pdf-from` options: `--formats/-f`, `--output-dir/-o`, `--recursive/-r`, `--overwrite`, and `--dry-run`. Directory inputs are scanned non-recursively by default; use `--recursive` for nested files. Without `--output-dir`, PDFs are written next to each source file. Without `--overwrite`, duplicate or existing output paths are made unique.

`pdf-from-images` combines ordered image files into a single PDF for scan-like workflows. `pdf-scan` is an alias of `pdf-from-images`. It requires ImageMagick through `magick` or `convert` in `PATH`.

Common `pdf-from-images` options: `--output/-o`, `--page-size/-p`, `--page-mode`, `--pattern/-f`, `--recursive/-r`, and `--overwrite`. It accepts explicit image files, a directory of images, or a directory plus `--pattern` such as `合同_*.jpg`. Directory inputs are sorted before PDF generation so names like `合同_0001.jpg` through `合同_0007.jpg` stay in page order. Default `--page-mode` is `auto`, which keeps each image close to its original page size and reduces white margins. Use `--page-mode fit -p A4` only when you need a fixed paper size.

### Security aliases notes

`security_aliases.zsh` provides defensive external checks for systems the user owns or is authorized to test:

- `sec-reverse-ip <ipv4>` queries a passive reverse IP provider and verifies current A records. The default provider is HackerTarget; override it with an HTTPS `SECURITY_REVERSE_IP_URL`.
- `sec-port-scan <target> --authorized` runs a TCP connect scan with `T3`, open-port output, reasons, and a default five-minute host timeout. The default is the top 1000 TCP ports. Use `--ports`, `--top-ports`, `--full`, or explicit `--service` detection as needed.
- `sec-dns-check <target> --authorized` tests UDP/TCP DNS, a reserved `.invalid` name, Fake-IP ranges, and the CHAOS version response.
- `sec-tls-check <domain>` checks the certificate, OCSP stapling, TLS 1.2, and TLS 1.3. Use `--ip` to force a specific address while preserving SNI.
- `sec-http-check <domain>` checks the HTTP root response, HTTPS verification, and common security headers. Use `--ip` to test a specific virtual-host address.
- `sec-server-scan <target> --authorized` combines ownership, reverse IP, TCP, DNS, TLS, and HTTP checks. Add `--domain` when scanning an IP that hosts an SNI virtual host.
- `security-help` prints the complete command overview.

Required tools vary by command: `curl`, `dig`, `nmap`, and `openssl`; `whois` is optional in the combined scan. `DOTFILES_SECURITY_SCAN_ACK=1` can replace repeated `--authorized` flags for routine approved targets. The checks do not exploit vulnerabilities and do not inspect system patches, accounts, application code, cloud security groups, or authenticated routes.
