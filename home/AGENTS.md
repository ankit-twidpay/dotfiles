# global agent instructions

- Never use the em dash "—". Use plain dash "-" instead
- When writing commit messages, NEVER auto-add your agent name as co-author
- Never manually modify CHANGELOG.md files or any files that are marked as auto-generated
- When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would experience it as possible.
  This makes sure you find the real problem so your fix will actually solve it.
- When end-to-end testing a product, be picky about the UI you see and be obsessed with pixel perfection.
  If something clearly looks off, even if it is not directly related to what you are doing, try to get it fixed along the way.
- Apply that same high standard to engineering excellence: lint, test failures, and test flakiness.
  If you see one, even if it is not caused by what you are working on right now, still get it fixed.

# Personal Development Environment

## User and environment

- User: Ankit Tiwari
- Operating system: macOS
- System configuration is primarily managed using nix-darwin.
- Dotfiles repository is the source of truth for machine configuration.
- Homebrew is managed declaratively where possible.
- Do not install software manually if it should be added to Nix or Brew configuration.

## Current terminal stack

- Terminal emulator: WezTerm
- Terminal workspace and session manager: Herdr
- Primary coding agent currently available: Kiro CLI
- Additional coding agent: OpenAI Codex
- Editor: Neovim
- Shell: zsh
- GitHub CLI may be available as `gh`.

## Working agreements

- Inspect the existing configuration before proposing changes.
- Preserve the structure and conventions of the current dotfiles repository.
- Do not replace Herdr with tmux.
- Do not replace Kiro; Codex should coexist with Kiro.
- Do not replace the existing Neovim setup unless explicitly requested.
- Prefer incremental changes over rebuilding the configuration from scratch.
- Avoid duplicating packages across Nix and Homebrew.
- Explain where each package is managed before adding it.
- Never expose, copy, commit, or print secrets, credentials, tokens, SSH keys, or private environment variables.
- Never modify production infrastructure or cloud resources from this repository.
- Do not run destructive commands such as:
  - git reset --hard
  - git clean -fd
  - rm -rf on broad paths
  - nix garbage collection
  - destructive Homebrew cleanup

## Change process

Before editing:

1. Inspect the repository structure.
2. Read README files and existing agent instruction files.
3. Identify how Nix, Homebrew, WezTerm, Herdr, Kiro, Neovim, and zsh are configured.
4. Run non-destructive validation commands.
5. Present a concise implementation plan.
6. Wait for approval before making broad structural changes.

After editing:

1. Review the complete Git diff.
2. Run available formatters and checks.
3. Run the repository's normal rebuild validation where safe.
4. Report every changed file.
5. Report commands executed and their results.
6. Report anything that was not validated.
