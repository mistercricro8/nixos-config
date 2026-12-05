# Params:
#   hostname - Tailscale hostname (required)
#   hostType - "client" | "server" | "both" (default "client")
#   extraFlags - additional flags for tailscale up (default [])
#   extraSetFlags - additional flags for tailscale set (default [])
{ inputs, lib, ... }:
{
  flake.factories.nixos."services/tailscale" =
    {
      hostname,
      hostType ? "client",
      extraFlags ? [ ],
      extraSetFlags ? [ ],
    }:
    { config, ... }:
    {
      sops.secrets."tailscale/globalAuthKey" = {
        sopsFile = inputs.self + "/secrets/tailscale.yaml";
        format = "yaml";
      };

      networking.firewall.trustedInterfaces = lib.mkDefault [ "tailscale0" ];
      networking.firewall.allowedUDPPorts = lib.mkDefault [ 41641 ];

      services.tailscale = {
        enable = true;
        useRoutingFeatures = lib.mkDefault hostType;
        authKeyFile = config.sops.secrets."tailscale/globalAuthKey".path;
        extraUpFlags = [
          "--operator=cricro"
          "--hostname=${hostname}"
          "--login-server=${inputs.private.secrets.tailscale.loginServer}"
          "--accept-routes"
          "--reset"
        ]
        ++ lib.optionals (lib.any (flag: lib.hasPrefix "--exit-node=" flag || flag == "--exit-node") extraFlags) [
          "--exit-node-allow-lan-access=true"
        ]
        ++ extraFlags;
        inherit extraSetFlags;
      };

      impermanence.directories = [
        {
          directory = "/var/lib/tailscale";
          mode = "0700";
        }
      ];
    };
}
