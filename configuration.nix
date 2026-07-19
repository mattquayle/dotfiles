{ ... }:

{
	# Determinate already managed the Nix daemon, so nix-darwin shouldn't.
	nix.enable = false;

	nixpkgs.config.allowUnfree = true;
	nixpkgs.hostPlatform = "aarch64-darwin";

	system.primaryUser = "matthewquayle";
	users.users.matthewquayle = {
		home = "/Users/matthewquayle";
	};
	system.stateVersion = 6;
	system.defaults = {
		NSGlobalDomain = {
			AppleInterfaceStyle = "Dark";
			KeyRepeat = 2;
			InitialKeyRepeat = 15;
			_HIHideMenuBar = true;
			AppleShowAllExtensions = true;
		};
		dock.autohide = true;
		finder.FXPreferredViewStyle = "Nlsv";
		trackpad.Clicking = true;
	};
	nix-homebrew = {
	  enable = true;
	  user = "matthewquayle";
	};
	homebrew = {
	  enable = true;
	  onActivation.cleanup = "zap";
	  onActivation.autoUpdate = true;
	  onActivation.extraFlags = [ "--force" ];
	  brews = [
            "herdr"
            "gh"
          ];
          casks = [
	    "wezterm"
            "codex"
	  ];
     };
}
