{ inputs, ... }:

{
  imports = [
    ../modules/darwin/system.nix
    ../modules/darwin/homebrew.nix
    inputs.nix-homebrew.darwinModules.nix-homebrew
    inputs.home-manager.darwinModules.home-manager
  ];

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.users.matthewquayle = import ../profiles/workstation.nix;
}
