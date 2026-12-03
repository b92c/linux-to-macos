{
  description = "Estacao macOS declarativa com nix-darwin + Home Manager (modelo hibrido)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      home-manager,
    }:
    let
      username = "dev";
      hostname = "macbook-pro";
    in
    {
      darwinConfigurations.${hostname} = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          (
            { pkgs, ... }:
            {
              # Habilita Flakes e CLI moderna do Nix
              # Nota: se usar o Determinate Nix Installer, mantenha nix.enable = false;
              nix.settings.experimental-features = [
                "nix-command"
                "flakes"
              ];

              # Pacotes CLI gerenciados de forma 100% reproduzivel pelo Nix
              environment.systemPackages = with pkgs; [
                git
                ripgrep
                fd
                jq
                tmux
                htop
                mise
              ];

              # Touch ID persistente para sudo (/etc/pam.d/sudo_local)
              security.pam.services.sudo_local.touchIdAuth = true;

              # Modelo hibrido: Nix gerencia CLI; Homebrew gerencia Casks e Mac App Store
              homebrew = {
                enable = true;
                onActivation = {
                  autoUpdate = false;
                  cleanup = "zap";
                };
                brews = [ "mas" ];
                casks = [
                  "ghostty"
                  "orbstack"
                ];
                masApps = { };
              };

              # Substitui scripts imperativos de "defaults write"
              system.defaults = {
                dock = {
                  autohide = true;
                  show-recents = false;
                  mru-spaces = false;
                };
                finder = {
                  AppleShowAllExtensions = true;
                  ShowPathbar = true;
                  FXPreferredViewStyle = "Nlsv";
                };
                screencapture = {
                  location = "~/Pictures/Screenshots";
                  disable-shadow = true;
                };
                NSGlobalDomain = {
                  ApplePressAndHoldEnabled = false;
                  KeyRepeat = 2;
                  InitialKeyRepeat = 15;
                  "com.apple.swipescrolldirection" = true;
                };
              };

              system.configurationRevision = self.rev or self.dirtyRev or null;
              system.stateVersion = 5;
            }
          )
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.${username} = {
              home.stateVersion = "24.11";

              home.sessionVariables = {
                XDG_CONFIG_HOME = "$HOME/.config";
                XDG_DATA_HOME = "$HOME/.local/share";
                XDG_CACHE_HOME = "$HOME/.cache";
                COPYFILE_DISABLE = "1";
              };

              programs.zsh = {
                enable = true;
                enableCompletion = true;
              };

              programs.git = {
                enable = true;
                userName = "Dev User";
                userEmail = "dev@example.com";
              };

              programs.ssh = {
                enable = true;
                extraConfig = ''
                  Host *
                    AddKeysToAgent yes
                    UseKeychain yes
                    IdentityFile ~/.ssh/id_ed25519
                '';
              };
            };
          }
        ];
      };
    };
}
