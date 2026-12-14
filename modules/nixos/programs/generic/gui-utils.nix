{ inputs, ... }:
{
  flake.factories.nixos."programs/generic/gui-utils" =
    {
      user ? "cricro",
    }:
    { pkgs, ... }:
    {
      users.users.${user}.packages = inputs.self.lib.util.filterInvalidPackages pkgs (
        with pkgs;
        [
          pavucontrol
          libreoffice-stable
          discord
          kdePackages.dolphin
          nwg-look
          lorien
          krita
          rnote
          localsend
          gsettings-desktop-schemas
          gtk3
          filezilla
          blender
          easyeffects
          prismlauncher
          scrcpy
          baobab
          kitty
          kdePackages.kdenlive
          heroic
          imv
        ]
      );

      dotfiles.profiles = [
        "kitty"
        "xsettingsd"
        "mimeapps"
        "mangohud"
        "sioyek"
        "imv"
        "easyeffects"
      ];

      impermanence.users.${user} = {
        directories = [
          ".config/discord"
          ".local/share/krita"
          ".cache/krita"
        ];
        symlinkFiles = [
          {
            file = ".config/kritarc";
            mode = "0600";
          }
          ".config/kritadisplayrc"
          ".config/kritashortcutsrc"
        ];
      };
    };
}
