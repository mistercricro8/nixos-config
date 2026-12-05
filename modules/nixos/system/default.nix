{ inputs, ... }:
{
  flake.modules.nixos."system/default" =
    {
      pkgs,
      ...
    }:
    {
      imports = (
        with inputs.self.modules;
        [
          nixos."system/nur"
          nixos."secrets/sops"
          nixos."services/derived-keys"
          nixos."system/vm-variant"
          nixos."users/nixremote"
          generic.constants
          generic.system-constants
          generic.dotfiles-options
          generic.impermanence-options
          generic.user-options
        ]
      );

      impermanence.directories = [
        {
          directory = "/etc/NetworkManager/system-connections";
          mode = "0700";
        }
        "/var/lib/NetworkManager"
        {
          directory = "/var/lib/docker";
          mode = "0710";
        }
      ];

      nixpkgs.config.allowUnfree = true;

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      networking.networkmanager.enable = true;
      networking.nameservers = [
        "1.1.1.1"
        "8.8.8.8"
      ];
      networking.networkmanager.dns = "systemd-resolved";
      services.resolved.enable = true;

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [
          "root"
          "cricro"
          "nixremote"
        ];
        substituters = [
          "https://hyprland.cachix.org"
          "https://cache.flox.dev"
          "https://nix-community.cachix.org"
          "https://cache.numtide.com"
          "https://ros.cachix.org"
        ];
        trusted-substituters = [
          "https://hyprland.cachix.org"
          "https://cache.flox.dev"
          "https://nix-community.cachix.org"
          "https://cache.numtide.com"
          "https://ros.cachix.org"
        ];
        trusted-public-keys = [
          "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
          "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
          "ros.cachix.org-1:dSyZxI8geDCJrwgvCOHDoAfOm5sV1wCPjBkKL+38Rvo="
        ];
        auto-optimise-store = true;
      };
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      programs.fish.enable = true;
      users.defaultUserShell = pkgs.fish;

      programs.nix-ld.enable = true;

      i18n.defaultLocale = "en_US.UTF-8";

      services.openssh = {
        enable = true;
        settings.PasswordAuthentication = false;
        settings.KbdInteractiveAuthentication = false;
      };

      services.locate.enable = true;

      virtualisation.docker.enable = true;

      security = {
        rtkit.enable = true;
        polkit.enable = true;
        polkit.enablePkexecWrapper = true;
      };

      environment.systemPackages = with pkgs; [
        gparted
        docker-buildx
        cifs-utils
      ];
    };
}
