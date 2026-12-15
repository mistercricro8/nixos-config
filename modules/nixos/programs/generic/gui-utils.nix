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
          jdk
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
          ".local/share/PrismLauncher"
          ".local/share/dolphin"
          ".config/heroic"
          "Games/Heroic"
          ".local/share/kdenlive"
          ".cache/kdenlive"
          ".config/blender"
          ".config/libreoffice"
          ".config/filezilla"
          ".local/share/localsend_app"
          ".local/share/lorien"
          ".config/lorien"
          ".config/rnote"
        ];
        symlinkFiles = [
          {
            file = ".config/kritarc";
            mode = "0600";
          }
          ".config/kritadisplayrc"
          ".config/kritashortcutsrc"
          ".config/dolphinrc"
          ".local/state/dolphinstaterc"
          ".config/kdenliverc"
          ".config/pavucontrol.ini"
        ];
      };
    };
}
