{ inputs, ... }:
{
  flake.factories.nixos."programs/browsers" =
    {
      user ? "cricro",
    }:
    { pkgs, ... }:
    let
      # https://github.com/NixOS/nixpkgs/pull/609708
      pywalfoxNative = pkgs.pywalfox-native.overrideAttrs {
        dontCheckPythonMetadata = true;
      };
    in
    {
      users.users.${user}.packages = inputs.self.lib.util.filterInvalidPackages pkgs (
        with pkgs;
        [
          firefox
          ungoogled-chromium
        ]
        ++ [ pywalfoxNative ]
      );

      systemd.user.services.pywalfox-install = {
        description = "Install Pywalfox native messaging manifest";
        wantedBy = [ "default.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pywalfoxNative}/bin/pywalfox install";
        };
      };

      impermanence.users.${user}.directories = [
        ".mozilla"
        ".config/mozilla"
        ".config/pywalfox"
        ".config/chromium"
      ];
    };
}
