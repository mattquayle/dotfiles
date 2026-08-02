{ ... }:

{
  nix-homebrew = {
    enable = true;
    user = "matthewquayle";
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";
    onActivation.autoUpdate = true;
    onActivation.extraFlags = [ "--force" ];
    brews = [ "herdr" "gh" ];
    casks = [ "wezterm" "codex" ];
  };
}
