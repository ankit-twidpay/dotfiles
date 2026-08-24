# Repository Guidelines

## Purpose and Architecture

This is Ankit Tiwari's macOS dotfiles repository. It was originally based partly on Kun Chen's dotfiles and has since been adapted for this system. The repo is the source of truth for nix-darwin, Homebrew, zsh, WezTerm, Herdr, Neovim, and agent configuration.

The Nix flake entry point is `flake.nix`. It defines `darwinConfigurations."mac"` for user `ankittiwari`, imports `configuration.nix`, enables nix-homebrew, and wires home-manager to `home.nix`. `configuration.nix` owns system defaults and Homebrew. `home.nix` owns user packages, zsh, Starship, and symlinks into `home/`.

## Important Files and Directories

- `flake.nix` - flake inputs and the `mac` nix-darwin configuration.
- `flake.lock` - pinned dependency revisions. Do not edit manually.
- `configuration.nix` - macOS defaults, nix-homebrew, Homebrew brews and casks.
- `home.nix` - Home Manager packages, zsh, Starship, and config symlinks.
- `bootstrap.sh` - first-machine setup and initial switch.
- `rebuild.sh` - normal rebuild command after setup.
- `home/.config/wezterm/wezterm.lua` - WezTerm config.
- `home/.config/herdr/config.toml` - Herdr config.
- `home/.config/nvim/` - limited Neovim config using lazy.nvim.
- `home/.claude/settings.json` - Claude local settings.
- `home/AGENTS.md` - shared personal agent policy symlinked to Claude, Codex, and opencode by `home.nix`.

No `.kiro/`, Kiro steering files, local skills, or local agent definition directories are currently checked in.

## Build and Rebuild Commands

- `./bootstrap.sh` - fresh-machine setup. It may install Determinate Nix, symlink the repo to `~/.dotfiles`, personalize `flake.nix`, and run the first switch.
- `./rebuild.sh` - normal apply command. It symlinks the repo to `~/.dotfiles` and runs `sudo darwin-rebuild switch --flake ~/.dotfiles#mac`.
- `nix flake check --no-build` - quick flake validation without building.
- `nix build .#darwinConfigurations.mac.system --dry-run` - verify the system closure plan without applying it.

Do not run a switch casually. Prefer non-destructive checks first, then ask before applying changes that affect the live machine.

## Package Management Rules

Homebrew is declarative in `configuration.nix`. Formulae belong in `homebrew.brews`; GUI apps belong in `homebrew.casks`. Current examples include `herdr`, `gh`, and `awscli` as brews, and `wezterm`, `kiro-cli`, `codex`, and `claude-code` as casks.

Nix user packages belong in `home.nix` under `home.packages`. Current examples include `ripgrep`, `fd`, `fzf`, `jq`, `lazygit`, `neovim`, and `nerd-fonts.hack`.

Avoid duplicating a package in both Nix and Homebrew. Explain where a new package is managed before adding it. Never install software manually if it should be represented in Nix or Homebrew config.

`homebrew.onActivation.cleanup = "zap"` in `configuration.nix` is intentional. It removes unlisted Homebrew packages on switch. Do not soften it to `uninstall` or `none`.

## Formatting and Validation

No repo-wide formatter or lint command is currently configured. Before completion, run the checks that match the files changed:

- Nix: `nix flake check --no-build` and `nix build .#darwinConfigurations.mac.system --dry-run`.
- Shell scripts: `bash -n bootstrap.sh rebuild.sh`.
- WezTerm: `wezterm --config-file home/.config/wezterm/wezterm.lua show-keys`.
- Herdr: inspect `home/.config/herdr/config.toml`; if Herdr exposes a validation command locally, use it.
- Neovim: `nvim --headless "+Lazy! sync" +qa` for plugin health, or `nvim --headless -u home/.config/nvim/init.lua +qa` for config loading.
- zsh: validate `home.nix` via Nix checks because zsh is configured through home-manager.
- Homebrew: validate through the Nix dry run before switching.

Review the complete `git diff` after every edit. Report changed files, commands run, results, and anything not validated.

## Agent and Configuration Notes

WezTerm, Herdr, Neovim, and Claude settings are edit-in-place symlink targets under `home/`. Changes to those files do not require copying into `~/.config`; `home.nix` uses `mkOutOfStoreSymlink`. Rebuild only when changing Nix-managed state such as packages, macOS defaults, or symlink declarations.

Keep Herdr as the terminal workspace and session manager. Do not replace it with tmux. Keep Kiro CLI and OpenAI Codex coexisting. Do not replace the current Neovim setup unless explicitly requested.

## Security and Secrets

Never expose, copy, commit, or print secrets, credentials, tokens, SSH keys, private environment variables, or cloud credentials. Files that must not contain secrets include `AGENTS.md`, `home/AGENTS.md`, `home.nix`, `configuration.nix`, `flake.nix`, `home/.claude/settings.json`, WezTerm, Herdr, Neovim, zsh, and GitHub workflow files. Use external secret managers or local-only ignored files instead.

Never commit `.no-mistakes/` validation evidence to this public repo. It is gitignored; if tooling stages it, remove it before merging.

## Prohibited Destructive Commands

Do not run destructive commands unless Ankit explicitly asks for the specific action:

- `git reset --hard`
- `git clean -fd`
- broad `rm -rf`
- Nix garbage collection
- destructive Homebrew cleanup
- commands that modify production infrastructure or cloud resources

Check `git status --short` before editing. Preserve uncommitted work, including user edits in files you need to touch.
