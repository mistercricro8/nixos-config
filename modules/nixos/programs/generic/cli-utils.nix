{ inputs, ... }:
{
  flake.factories.nixos."programs/generic/cli-utils" =
    {
      user ? "cricro",
    }:
    { pkgs, ... }:
    {
      users.users.${user}.packages = inputs.self.lib.util.filterInvalidPackages pkgs (
        with pkgs;
        [
          bubblewrap
          htop
          tree
          btop
          fd
          nix-output-monitor
          eza
          dust
          ncdu
          jq
          poppler
          ripgrep
          openssl
          ripdrag
          resvg
          p7zip
          tldr
          lazygit
          hyperfine
          nh
          playerctl
          gnupg
          nixd
          fzf
          fuzzel
          starship
          atuin
          yazi
          bat
          micro
          libsecret
          gh
          glab
          git
          delta
          wineWow64Packages.unstableFull
          winetricks
          zellij
          uv
          nodejs
          pnpm
        ]
      );

      dotfiles.profiles = [
        "scripts"
        "fish"
        "matugen"
        "starship"
        "yazi"
        "micro"
        "bat"
        "atuin"
        "git"
        "ssh"
      ];

      userConfig.${user}.fish.integrations = {
        dms-theme = {
          order = 10;
          text = ''
            if status is-interactive
              fish_config theme choose dms
            end
          '';
        };
        starship = ''
          if test "$TERM" != "dumb"
            ${pkgs.starship}/bin/starship init fish | source
          end
        '';
        fzf = {
          order = 40;
          text = ''
            ${pkgs.fzf}/bin/fzf --fish | source
          '';
        };
        atuin = ''
          ${pkgs.atuin}/bin/atuin init fish | source
        '';
      };

      hjem.users.${user}.files = {
        ".java/current" = {
          source = "${pkgs.jdk}";
          type = "symlink";
          clobber = true;
        };
      };

      impermanence.users.${user}.directories = [
        {
          directory = ".gnupg";
          mode = "0700";
        }
        ".local/share/atuin"
        ".config/gh"
        ".config/glab-cli"
        ".cache/uv"
        ".local/share/uv"
        ".cache/pnpm"
        ".local/share/pnpm"
        ".wine"
        ".local/share/wineprefixes"
        ".cache/winetricks"
        ".config/zellij"
        ".cache/zellij"
      ];
    };
}
