# Alias Development Instructions

Apply the [Zshrc Aliases Development Guide](../../../../docs/ZSHRC_ALIASES_GUIDE.md) when editing this directory. It is the shared standard for examples, compatibility, and testing.

- Keep plain command substitutions as aliases. For workflows, define a normal `_category_aliases_command_name` function and expose it with `alias command-name='_category_aliases_command_name'`; do not use anonymous function aliases.
- Use 2 spaces, normal shell quoting, local variables, and `"$@"` for forwarding. Avoid Zsh special variables such as `path` and `status`.
- Merge only related operation flows. Use a small mode argument or `case` when useful, and preserve old public entries as thin delegates. Avoid generic dispatch frameworks and unnecessary helper layers.
- Validate inputs the wrapper interprets and preserve checks protecting destructive actions, overwrites, authorization, and remote execution. Let native commands validate their own options and report ordinary failures.
- Do not repeat dependency checks or print usage on every invocation. Show focused help on request or invalid wrapper input; transparent wrappers should retain native help behavior.
- Preserve native exit statuses. Guard dependent steps; cleanup or success output must not hide failure. Do not change global shell options or interactive traps while sourcing.
- Use `mktemp` for temporary resources, check creation, and scope cleanup to the invocation. Document necessary configuration and platform-specific behavior.
- Use English comments/output and a short `# Description: ...` file header. Keep alias comments useful to help discovery; omit repetitive banners and prose.
- Run `zsh -n` and relevant safe behavior checks. Use `bash -n` for files intentionally kept within the shared syntax subset. Verify legacy entrypoints and failing-command statuses without executing destructive operations.

Keep functions as small as their actual behavior permits. Robustness should protect meaningful boundaries, not duplicate the underlying tool's entire parser or error handling.
