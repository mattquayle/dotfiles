# Cross-platform Nix and package matrix

## Decision

Use one root `nixpkgs` lock for `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`, and build the same Home Manager Portable Core from it on every target. Keep the existing `nix-darwin` output for the Mac and add standalone Home Manager outputs for DGX Spark, WSL2, and development containers. Do not add a native Windows Nix target: the Portable Core runs inside x86-64 Ubuntu WSL2.

All Portable Core packages should come from the root Nix package graph except Herdr. At the repository's pinned Nixpkgs revision Herdr is not present, so add Herdr's official flake as a separately locked input and consume `herdr.packages.${system}.default`. Pin its `v0.7.5` tag through `flake.lock`; do not keep installing Herdr or Codex through auto-updating Homebrew.

This gives exact application versions per release of these dotfiles. The build output is necessarily platform-specific, so "exact" means the same declared application version and locked sources, not byte-identical Linux and Darwin binaries.

## What the current lock guarantees

The repository locks Nixpkgs to `fc51889f81924f15fba77a3c0b79cfb3f78fe0d4`, Home Manager to `4ce190229c73d44536caa7072f6308fb2d8feeb3`, and nix-darwin to `c3e90c89649b07d1a96e4b9dd6cd0d6e44b91a74`. A Nix lock file maps otherwise moving inputs to exact immutable revisions, which is the reproducibility boundary for the package graph ([Nix lock-file reference](https://releases.nixos.org/nix/nix-2.25.5/manual/command-ref/new-cli/nix3-flake.html#lock-files)). Home Manager's release branches correspond to NixOS releases, so the current `release-26.05` input is the correct series to follow the 26.05 Nixpkgs input ([Home Manager release policy](https://github.com/nix-community/home-manager/tree/release-26.05#releases)).

The `nixpkgs-26.05-darwin` branch name does not restrict the package set to Darwin. At the exact locked revision, Nixpkgs exposes `x86_64-linux` as Tier 1, `aarch64-linux` as Tier 2, and `aarch64-darwin` as an additional platform with sufficient native compilation support ([locked Nixpkgs system list](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/lib/systems/flake-systems.nix)). Therefore a second Nixpkgs input for Linux would reduce consistency without solving an identified package gap.

The current flake only constructs `aarch64-darwin`; this report establishes source and metadata support for the other targets, not successful builds. Nix was not installed in the research environment, so all three activation packages still need to be evaluated and built in CI or on their native machines before the matrix is accepted.

## Portable Core matrix

Legend: **yes** means the locked source either explicitly declares the platform family or has no narrower platform restriction and contains no target-specific exclusion. It does not replace the required native build check.

| Component | Pinned version | aarch64-darwin | aarch64-linux | x86_64-linux | License | Source and notes |
| --- | ---: | :---: | :---: | :---: | --- | --- |
| Git | 2.54.0 | yes | yes | yes | GPL-2.0 | Nixpkgs declares all platforms and contains explicit Darwin handling ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/gi/git/package.nix)). |
| Zsh | 5.9.1 | yes | yes | yes | MIT-like Zsh license | The derivation has Linux-only build additions rather than a Linux-only restriction ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/zs/zsh/package.nix)). |
| Starship | 1.25.1 | yes | yes | yes | ISC | The derivation includes an aarch64-Darwin-specific build hook ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/st/starship/package.nix)). |
| Neovim | 0.12.4 | yes | yes | yes | Apache-2.0 and Vim | Nixpkgs declares Unix platforms and includes Darwin-specific Lua library handling ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/ne/neovim-unwrapped/package.nix)). |
| ripgrep | 15.1.0 | yes | yes | yes | MIT or Unlicense | Nixpkgs declares all platforms ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/ri/ripgrep/package.nix)). |
| fd | 10.4.2 | yes | yes | yes | Apache-2.0 or MIT | No narrower platform restriction is declared ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/fd/fd/package.nix)). |
| fzf | 0.72.0 | yes | yes | yes | MIT | Nixpkgs declares Unix platforms ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/fz/fzf/package.nix)). |
| jq | 1.8.1 | yes | yes | yes | MIT | Nixpkgs declares Unix platforms and applies the pinned security patches in the derivation ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/jq/jq/package.nix)). |
| lazygit | 0.61.1 | yes | yes | yes | MIT | No narrower platform restriction is declared ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/la/lazygit/package.nix)). |
| GitHub CLI | 2.96.0 | yes | yes | yes | MIT | Replace the Homebrew formula with this locked Nix package; no narrower platform restriction is declared ([locked package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/gh/gh/package.nix)). |
| Codex | 0.133.0 | yes | yes | yes | Apache-2.0 | Replace the Homebrew cask with the locked source build. Nixpkgs declares Unix platforms, and its pinned Rusty V8 archive table has hashes for all three targets ([package](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/co/codex/package.nix), [architecture hashes](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/co/codex/librusty_v8.nix)). |
| Herdr | 0.7.5 | yes | yes | yes | Apache-2.0 | Missing from the locked Nixpkgs revision. Its official tagged flake exposes all three systems and builds the package from source ([v0.7.5 flake](https://github.com/herdrdev/herdr/blob/v0.7.5/flake.nix), [package](https://github.com/herdrdev/herdr/blob/v0.7.5/nix/package.nix), [release](https://github.com/herdrdev/herdr/releases/tag/v0.7.5)). |

Every package in this matrix is free software according to its package metadata. The Portable Core therefore does not require `allowUnfree = true`. Replace the repository's blanket unfree setting with no unfree permission, or later with an explicit allow-list for a genuinely host-only exception. Nixpkgs rejects unfree, broken, insecure, and unsupported packages by default during evaluation; unfree packages are also not built by the public Nixpkgs CI ([Nixpkgs package-problem policy](https://nixos.org/manual/nixpkgs/stable/#chap-packageconfig)).

## Neovim plugin pinning

`home/.config/nvim/lazy-lock.json` already fixes all eight plugin revisions by Git commit, so the same plugin code can run on all targets. These plugins are Lua configuration and have no platform-specific selection in this repository. However, `lua/plugin.lua` bootstraps lazy.nvim from the moving `stable` branch on first launch, and plugin materialization happens outside the Nix store. The lock file provides version selection but not a fully offline, Nix-built environment.

Treat this as a temporary compatibility exception. Keep `lazy-lock.json` authoritative initially, run a non-interactive locked plugin sync during each development-container image build, and fail the build if the locked commits cannot be fetched. Long term, move plugin sources into fixed-output Nix derivations or Nixpkgs `vimPlugins` only if the exact locked revisions can be preserved. Do not silently replace the commits with whatever versions happen to be in Nixpkgs.

## Explicit compatibility exceptions

- **Host GUI and integration packages:** WezTerm, Nerd Fonts, Bitwarden Desktop, Docker Desktop, Windows Terminal, clipboard providers, and OS credential helpers are not Portable Core packages. Manage them in the macOS or Windows bootstrap, or in a target-specific Home Manager module. Their versions may be broadly compatible rather than identical. Development containers remain headless and omit them.
- **Homebrew and winget:** These are bootstrap or host-exception managers, not sources for permanent Portable Core packages. Homebrew's current activation-time auto-update makes Codex, Herdr, and `gh` drift independently and must not own them after migration.
- **Project package managers:** `npm`, `uv`, Cargo, CUDA toolkits, and language runtimes remain project-owned. A project pins and supplies them through its own Nix dev shell, container layer, or lockfile. They should not be added as unversioned global tools merely to make the base image convenient.
- **Nix implementation version:** Determinate Nix on the Mac and the chosen Linux/WSL/container installer can differ at first. The package graph remains locked, but the implementation version must satisfy the flake inputs and should be recorded by bootstrap diagnostics. Standardizing Nix itself can be a later decision if evaluation differs.
- **Login shell and clipboard behavior:** Home Manager can install and configure Zsh everywhere, but setting it as the account login shell and connecting Neovim to macOS, Wayland, X11, or a host clipboard are target-specific activation concerns, not package-version gaps.
- **Codex packaging tests:** The pinned Nixpkgs Codex derivation disables its upstream test suite because tests require networking and host facilities, although it performs a version install check. The three native Codex builds and a startup smoke test must therefore be release gates rather than inferred from metadata alone ([locked Codex derivation](https://github.com/NixOS/nixpkgs/blob/fc51889f81924f15fba77a3c0b79cfb3f78fe0d4/pkgs/by-name/co/codex/package.nix)).
- **Herdr's second package graph:** The official Herdr flake brings its own locked Nixpkgs and Rust overlay. Accept that separate graph initially because it is the upstream-supported package and covers every target. Do not force its `nixpkgs` input to follow the root until CI proves `v0.7.5` builds with the root 26.05 package set.

## Required implementation and release gates

The flake should expose named buildable outputs for the Portable Core rather than relying only on activation:

1. `homeConfigurations` for the Mac user on `aarch64-darwin`, DGX user on `aarch64-linux`, and WSL user on `x86_64-linux`.
2. A package or profile output for the immutable container snapshot on both Linux architectures.
3. A check per system that evaluates the Home Manager activation package and directly builds Codex and Herdr, so those two fast-moving packages cannot hide behind metadata.

Before a dotfiles revision is released, require:

- `nix flake check` with no unlocked-input change;
- native builds of the `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux` activation packages;
- image builds for ARM64 and x86-64 development containers;
- version assertions for every row in the matrix;
- startup smoke tests for Zsh, Starship, Neovim with the locked plugins, Codex, Herdr, `gh`, and lazygit; and
- a license assertion that the Portable Core evaluates without blanket `allowUnfree`.

If a package later fails only one target, first pin or patch that package in the shared flake and retain the same upstream version. Declare a platform-specific substitute only when the shared version cannot reasonably work, record it as an explicit exception, and test the substitute's compatible behavior. Do not split the whole Linux and Darwin package graphs to work around one package.
