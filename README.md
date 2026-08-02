# Dotfiles

Personal Nix-Darwin and Home Manager configuration for the Mac development
environment. This repository is intentionally personal-first: it exposes one
Mac target, not a reusable multi-user framework.

## Use it on this Mac

Clone the repository at the stable editable location used by the configuration:

```sh
git clone https://github.com/mattquayle/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles
./rebuild.sh
```

`rebuild.sh` refreshes the `~/.dotfiles` compatibility link and activates
`darwinConfigurations.mac`. It will request an administrator password for the
Nix-Darwin switch.

To inspect the configuration without activating it:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.mac.system --no-link
```

## Configuration layout

- `targets/mac.nix` composes the Mac target.
- `profiles/portable-core.nix` defines the shared developer tools, shell,
  prompt, and identity.
- `profiles/workstation.nix` adds long-lived workstation integrations.
- `modules/darwin/` contains Mac system and Homebrew declarations.
- `modules/` contains Home Manager modules for identity, tools, shell, prompt,
  and editable application integrations.
- `home/` contains editable application configuration linked into the user
  home directory.

`configuration.nix` is a thin Mac entry wrapper. `flake.nix` keeps the public
interface at `darwinConfigurations.mac`.

## Local state and rollback

The exact Mac migration baseline is deliberately stored only in the ignored
`migration-baseline.local.md` file because it contains host-specific metadata.
`migration.md` records the preservation contract for the migration.

Generated local state, including Herdr sessions and logs, remains ignored.
Do not put credentials, machine tokens, or personal session data in this
repository.

If an activation is not suitable, use the recorded local migration baseline as
the rollback reference and rerun the previous known-good generation with
Nix-Darwin.
