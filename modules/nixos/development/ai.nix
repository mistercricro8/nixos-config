{ inputs, ... }:
{
  flake.factories.nixos."development/ai" =
    {
      user ? "cricro",
    }:
    { pkgs, lib, ... }:
    let
      llmPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      # TODO: remove whenever llm-agents.nix stops patchelf-ing agent-browser-linux-x64
      # (patchelf changes its sha256, breaking orcad-template/orcad-template.json validation)
      orcaFixed = llmPkgs.orca.overrideAttrs (
        old:
        assert lib.hasInfix "! -name orcad-template" old.postFixup;
        {
          postFixup = builtins.replaceStrings
            [ "! -name orcad-template" ]
            [ "! -name orcad-template ! -name agent-browser-linux-x64" ]
            old.postFixup;
        }
      );
    in
    {
      users.users.${user}.packages = inputs.self.lib.util.filterInvalidPackages pkgs (
        lib.flatten [
          (with llmPkgs; [
            antigravity-cli
            omp
          ])
          [
            orcaFixed
          ]
        ]
      );

      nixpkgs.config.android_sdk.accept_license = true;

      networking.firewall.allowedTCPPorts = [ 6768 ];

      dotfiles.profiles = [
        "gemini"
        "omp"
        "agents"
        "orca-dms"
      ];

      impermanence.users.${user}.directories = [
        ".gemini"
        ".omp"
        ".config/orca"
        ".orca"
      ];
    };
}
