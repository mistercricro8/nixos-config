{ ... }:
{
  flake.modules.generic.impermanence-options =
    { config, lib, ... }:
    let
      mkEntryType =
        key:
        lib.types.coercedTo lib.types.str (p: { ${key} = p; }) (
          lib.types.submodule {
            freeformType = lib.types.attrsOf lib.types.anything;
            options.${key} = lib.mkOption {
              type = lib.types.str;
              description = "Path to persist (${key}).";
            };
          }
        );

      dirEntryType = mkEntryType "directory";
      fileEntryType = mkEntryType "file";

      userSubmodule = lib.types.submodule {
        options = {
          directories = lib.mkOption {
            type = lib.types.listOf dirEntryType;
            default = [ ];
            description = "User directories to persist relative to the user's home.";
          };
          files = lib.mkOption {
            type = lib.types.listOf fileEntryType;
            default = [ ];
            description = "User files to persist relative to the user's home.";
          };
          symlinkFiles = lib.mkOption {
            type = lib.types.listOf fileEntryType;
            default = [ ];
            description = "User files persisted as seeded symlinks (how = \"symlink\"; createLinkTarget = true;), safe for atomic-rename writers like KConfig/QSaveFile.";
          };
        };
      };
    in
    {
      options.impermanence = {
        enable = lib.mkEnableOption "impermanence (ephemeral root/home wipe and preservation)";

        _moduleImported = lib.mkOption {
          type = lib.types.bool;
          default = false;
          internal = true;
          description = "Internal marker set by nixos.\"system/impermanence\" to verify the backend module is imported.";
        };

        device = lib.mkOption {
          type = lib.types.str;
          default = "/dev/disk/by-partlabel/disk-main-root";
          description = "Block device mounted in initrd to rotate ephemeral Btrfs subvolumes.";
        };

        persistPath = lib.mkOption {
          type = lib.types.str;
          default = "/persist";
          description = "Persistent storage mount path.";
        };

        wipeRoot = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to rotate the root Btrfs subvolume in initrd on boot.";
        };

        wipeHome = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to rotate the home Btrfs subvolume in initrd on boot.";
        };

        retentionDays = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 3;
          description = "Days before old rotated root/home subvolumes are pruned.";
        };

        primaryUser = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = "cricro";
          description = "Primary user receiving base user directories (e.g. .ssh) when impermanence is enabled.";
        };

        directories = lib.mkOption {
          type = lib.types.listOf dirEntryType;
          default = [ ];
          description = "System-wide directories to persist.";
        };

        files = lib.mkOption {
          type = lib.types.listOf fileEntryType;
          default = [ ];
          description = "System-wide files to persist.";
        };

        symlinkFiles = lib.mkOption {
          type = lib.types.listOf fileEntryType;
          default = [ ];
          description = "System-wide files persisted as seeded symlinks (how = \"symlink\"; createLinkTarget = true;).";
        };

        users = lib.mkOption {
          type = lib.types.attrsOf userSubmodule;
          default = { };
          description = "Per-user directories, files, and seeded symlink files to persist.";
        };
      };

      config.assertions = [
        {
          assertion = !config.impermanence.enable || config.impermanence._moduleImported;
          message = "impermanence.enable is true, but inputs.self.modules.nixos.\"system/impermanence\" is not imported.";
        }
      ];
    };
}
