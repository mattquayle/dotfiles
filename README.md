# macOS dotfiles

Declarative configuration for an Apple Silicon Mac, built with [nix-darwin](https://github.com/nix-darwin/nix-darwin), [Home Manager](https://github.com/nix-community/home-manager), and [nix-homebrew](https://github.com/zhaofengli/nix-homebrew).

The flake configures macOS defaults, Homebrew applications, command-line tools, Zsh, Git, Starship, Neovim, WezTerm, Herdr, and Codex. Most application configuration is linked directly from this repository, so the repository remains the source of truth.

> [!WARNING]
> This is a personal configuration, not a portable starter template. The username `matthewquayle`, home directory `/Users/matthewquayle`, Git identity, trusted Codex project paths, and Apple Silicon platform are hard-coded. Review and replace them before applying the flake on another machine.

## What this configures

### macOS

- Apple Silicon (`aarch64-darwin`)
- Dark appearance
- Fast key repeat and reduced initial key delay
- Automatically hidden menu bar and Dock
- Finder list view and visible filename extensions
- Tap-to-click on the trackpad
- `matthewquayle` as the primary user

The Nix daemon is deliberately not managed by nix-darwin (`nix.enable = false`) because this setup expects [Determinate Nix](https://docs.determinate.systems/determinate-nix/) to manage it.

### Packages and applications

Nix installs these user packages through Home Manager:

- `ripgrep`
- `fd`
- `fzf`
- `jq`
- `lazygit`
- `neovim`
- Hack Nerd Font

Homebrew installs:

| Type | Packages |
| --- | --- |
| Formulae | `gh`, `herdr` |
| Casks | `codex`, `wezterm` |

Homebrew updates automatically during activation. Cleanup is set to `zap`, so formulae and casks that are not declared in [`configuration.nix`](configuration.nix) may be removed.

### Shell and developer tools

- Zsh with autosuggestions and syntax highlighting
- Starship prompt with Git status and command duration
- Neovim with lazy.nvim, Snacks, Oil, Neogit, Gitsigns, Diffview, and Which Key
- WezTerm using Rose Pine Moon, Hack Nerd Font, transparency, and background blur
- Herdr with tmux-style pane and tab controls
- Codex defaults, trusted project paths, status-line settings, and global agent instructions

## Repository layout

```text
.
├── flake.nix                 # Inputs and the `mac` nix-darwin configuration
├── flake.lock                # Reproducible input revisions
├── configuration.nix         # macOS defaults, users, Homebrew, and host settings
├── home.nix                  # Home Manager packages, shell, Git, prompt, and links
├── rebuild.sh                # Links the repo to ~/.dotfiles and activates the flake
└── home/
    ├── AGENTS.md             # Global Codex agent instructions
    ├── .codex/config.toml    # Codex configuration
    └── .config/
        ├── herdr/config.toml
        ├── nvim/             # Neovim configuration and locked plugins
        └── wezterm/wezterm.lua
```

The flake composes the configuration in this order:

```text
flake.nix
├── configuration.nix                 nix-darwin and Homebrew
├── nix-homebrew module
└── Home Manager module
    └── home.nix
        └── out-of-store links into home/
```

`home.nix` uses out-of-store symlinks for the application configuration. After the first successful activation, files such as `~/.config/nvim/init.lua` resolve back into this checkout through `~/.dotfiles`.

## Prerequisites

- An Apple Silicon Mac
- The `matthewquayle` macOS account, unless the configuration is personalized first
- Administrator access for `sudo`
- Git
- [Determinate Nix](https://docs.determinate.systems/getting-started/individuals/)

Before activating, back up any existing files that Home Manager will manage:

- `~/.config/nvim`
- `~/.config/wezterm`
- `~/.config/herdr`
- `~/.codex/config.toml`
- `~/.codex/AGENTS.md`

Home Manager may refuse to activate when a regular file already occupies one of these paths.

## Installation

Clone the repository:

```bash
git clone https://github.com/mattquayle/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles
```

Create the stable path used by Home Manager:

```bash
ln -sfn "$PWD" ~/.dotfiles
```

On a machine where nix-darwin is not installed yet, bootstrap and activate the `mac` configuration with the pinned 26.05 branch:

```bash
sudo nix run nix-darwin/nix-darwin-26.05#darwin-rebuild -- \
  switch --flake ~/.dotfiles#mac
```

For later activations, use the repository helper:

```bash
./rebuild.sh
```

The script refreshes the `~/.dotfiles` symlink and runs:

```bash
sudo darwin-rebuild switch --flake ~/.dotfiles#mac
```

Restart applications that do not reload their configuration automatically. Starting a new shell is the simplest way to pick up shell and environment changes.

## Daily workflow

1. Edit the Nix or application configuration in this repository.
2. Review the change with `git diff`.
3. Build without activating when the change is risky:

   ```bash
   darwin-rebuild build --flake .#mac
   ```

4. Apply the configuration:

   ```bash
   ./rebuild.sh
   ```

5. Commit both the source change and any intentionally updated lock file.

Changes inside the linked Neovim, WezTerm, Herdr, and Codex files are visible at their managed paths immediately. Package changes, macOS defaults, Homebrew declarations, and new Home Manager links require a rebuild.

## Updating dependencies

Update every flake input and inspect the resulting lock-file changes:

```bash
nix flake update
git diff -- flake.lock
darwin-rebuild build --flake .#mac
./rebuild.sh
```

To update one input only:

```bash
nix flake update nixpkgs
```

Neovim plugins are pinned separately in `home/.config/nvim/lazy-lock.json`. Update them from Neovim with `:Lazy update`, test the editor, and commit the changed lock file.

## Personalizing the configuration

To use this repository for another account, update all identity- and machine-specific values before the first activation:

| File | Values to review |
| --- | --- |
| [`flake.nix`](flake.nix) | Home Manager username and the `mac` configuration name |
| [`configuration.nix`](configuration.nix) | `system.primaryUser`, `users.users`, home directory, Homebrew user, and `hostPlatform` |
| [`home.nix`](home.nix) | Home Manager username, home directory, Git identity, packages, aliases, and managed links |
| [`home/.codex/config.toml`](home/.codex/config.toml) | Model preferences and trusted project paths |
| [`home/AGENTS.md`](home/AGENTS.md) | Global instructions applied to Codex sessions |

If the flake configuration is renamed from `mac`, update the `#mac` selector in `rebuild.sh` as well.

## Key bindings and aliases

### Zsh

| Input | Action |
| --- | --- |
| `Ctrl-F` | Accept the current autosuggestion |
| `..` | Move to the parent directory |
| `add` | Stage all Git changes |
| `push` / `pull` | Run the corresponding Git command |
| `m` | Switch to the `main` branch |
| `co` | Start Codex with `--full-auto` |

### Neovim

The leader key is Space.

| Input | Action |
| --- | --- |
| `Esc` in normal mode | Save the current buffer |
| `Ctrl-A` | Select the entire buffer |
| `<leader>e` | Open the Oil file browser |
| `<leader>f` | Find files with Snacks |
| `<leader>s` | Search text with Snacks |
| `<leader>b` | Pick an open buffer |
| `<leader>g` | Open Neogit |
| `gd` | Find LSP definitions |

Pasting over a visual selection preserves the original clipboard contents.

### Herdr

Herdr uses `Ctrl-B` as its prefix. Prefix plus `H/J/K/L` moves focus, `"` and `%` split panes, `C` opens a tab, `&` closes a tab, `W` opens the workspace picker, `G` jumps to a target, and `Y` enters copy mode.

## Validation

There is no standalone test suite. Use the configuration build as the main validation step:

```bash
darwin-rebuild build --flake .#mac
```

Useful lightweight checks include:

```bash
nix flake check --no-build
bash -n rebuild.sh
```

A successful `build` evaluates the nix-darwin and Home Manager modules without changing the active system. `switch` both builds and activates them.

## Troubleshooting

### `darwin-rebuild: command not found`

Run the bootstrap command from the installation section. Once the first generation is active, `darwin-rebuild` is available for `rebuild.sh`.

### The flake refers to the wrong user or home directory

Replace every hard-coded account value listed in the personalization table. Partial changes can produce assertions, incorrect ownership, or links into another home directory.

### Home Manager reports an existing-file collision

Move the conflicting file or directory to a backup location, then rebuild. Compare it with the repository version before deleting the backup.

### An undeclared Homebrew package disappears

This configuration uses `homebrew.onActivation.cleanup = "zap"`. Add any package or application that should persist to `brews` or `casks` in `configuration.nix` before rebuilding.

### A Neovim plugin fails after an update

Restore the previous `lazy-lock.json`, or use Git to inspect which plugin revisions changed. The lock file is the reproducibility boundary for plugins and should not be edited by hand.

## Notes on tracked state

- `flake.lock` and Neovim's `lazy-lock.json` are intentionally version-controlled.
- Herdr session state is ignored through `.gitignore`.
- Machine-local logs and `.DS_Store` files are ignored.
- Do not commit credentials, access tokens, or other secrets to the Codex or application configuration.
