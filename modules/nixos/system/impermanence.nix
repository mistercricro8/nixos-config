{ inputs, lib, ... }:
let
  baseSystemDirectories = [
    "/var/log"
    {
      directory = "/var/lib/nixos";
      inInitrd = true;
    }
    {
      directory = "/var/lib/systemd";
      inInitrd = true;
    }
    {
      directory = "/var/lib/sops-nix";
      inInitrd = true;
    }
  ];

  baseSystemFiles = [
    {
      file = "/etc/machine-id";
      inInitrd = true;
    }
  ]
  ++
    map
      (file: {
        inherit file;
        how = "symlink";
        configureParent = true;
      })
      [
        "/etc/ssh/ssh_host_rsa_key"
        "/etc/ssh/ssh_host_rsa_key.pub"
        "/etc/ssh/ssh_host_ed25519_key"
        "/etc/ssh/ssh_host_ed25519_key.pub"
        "/etc/ssh/ssh_host_mldsa44_ed25519_key"
        "/etc/ssh/ssh_host_mldsa44_ed25519_key.pub"
      ];

  baseUserDirectories = [
    {
      directory = ".ssh";
      mode = "0700";
    }
  ];

  normalizeEntry = key: entry: if builtins.isString entry then { ${key} = entry; } else entry;

  mergeByKey =
    key: entries:
    builtins.attrValues (
      builtins.foldl' (
        acc: raw:
        let
          entry = normalizeEntry key raw;
          path = entry.${key};
        in
        acc // { ${path} = (acc.${path} or { }) // entry; }
      ) { } entries
    );

  mkSeededSymlink =
    entry:
    (normalizeEntry "file" entry)
    // {
      how = "symlink";
      createLinkTarget = true;
    };
in
{
  flake.modules.nixos."system/impermanence" =
    {
      config,
      utils,
      ...
    }:
    let
      cfg = config.impermanence;
      enableInitrdWipe = cfg.wipeRoot || cfg.wipeHome;
      wipeScript = ''
        mkdir -p /btrfs_tmp
        mount ${cfg.device} /btrfs_tmp
        trap 'umount -l /btrfs_tmp 2>/dev/null || true' EXIT

        ${lib.optionalString cfg.wipeRoot ''
          if [ -e /btrfs_tmp/root ]; then
            mkdir -p /btrfs_tmp/old_roots
            timestamp=$(date --date="@$(stat -c %Y /btrfs_tmp/root)" "+%Y-%m-%-d_%H:%M:%S")
            if [ -e "/btrfs_tmp/old_roots/$timestamp" ]; then
              timestamp="$timestamp-$(date +%s)"
            fi
            mv /btrfs_tmp/root "/btrfs_tmp/old_roots/$timestamp"
          fi
          btrfs subvolume create /btrfs_tmp/root
        ''}

        ${lib.optionalString cfg.wipeHome ''
          if [ -e /btrfs_tmp/home ]; then
            mkdir -p /btrfs_tmp/old_homes
            timestamp=$(date --date="@$(stat -c %Y /btrfs_tmp/home)" "+%Y-%m-%-d_%H:%M:%S")
            if [ -e "/btrfs_tmp/old_homes/$timestamp" ]; then
              timestamp="$timestamp-$(date +%s)"
            fi
            mv /btrfs_tmp/home "/btrfs_tmp/old_homes/$timestamp"
          fi
          btrfs subvolume create /btrfs_tmp/home
        ''}

        find /btrfs_tmp/old_roots /btrfs_tmp/old_homes -mindepth 1 -maxdepth 1 -mtime +${toString cfg.retentionDays} 2>/dev/null | while read -r old_subvol; do
          [ -n "$old_subvol" ] && btrfs subvolume delete --recursive "$old_subvol"
        done || true
      '';

      allSystemFiles = mergeByKey "file" (
        baseSystemFiles ++ cfg.files ++ map mkSeededSymlink cfg.symlinkFiles
      );

      hasMachineId = builtins.any (entry: entry.file == "/etc/machine-id") allSystemFiles;

      hasSopsSecrets =
        (config ? sops)
        && (config.sops.useSystemdActivation or false)
        && lib.any (s: !(s.neededForUsers or false)) (lib.attrValues config.sops.secrets);

      userNames = lib.unique (
        (builtins.attrNames cfg.users) ++ (lib.optional (cfg.primaryUser != null) cfg.primaryUser)
      );

      mergedUsers = lib.genAttrs userNames (
        userName:
        let
          userCfg = cfg.users.${userName} or { };
          baseDirs = lib.optionals (userName == cfg.primaryUser) baseUserDirectories;
        in
        {
          directories = mergeByKey "directory" (baseDirs ++ (userCfg.directories or [ ]));
          files = mergeByKey "file" (
            (userCfg.files or [ ]) ++ map mkSeededSymlink (userCfg.symlinkFiles or [ ])
          );
        }
      );
    in
    {
      imports = [ inputs.preservation.nixosModules.preservation ];

      config = lib.mkMerge [
        {
          impermanence = {
            _moduleImported = true;
            enable = lib.mkDefault true;
          };
        }
        (lib.mkIf cfg.enable {
          boot.initrd.systemd.services.wipe-root = lib.mkIf enableInitrdWipe {
            unitConfig.DefaultDependencies = false;
            serviceConfig.Type = "oneshot";
            wantedBy = [ "initrd.target" ];
            before = [ "sysroot.mount" ];
            requires = [ "${utils.escapeSystemdPath cfg.device}.device" ];
            after = [
              "${utils.escapeSystemdPath cfg.device}.device"
              "local-fs-pre.target"
            ];
            script = wipeScript;
          };

          preservation = {
            enable = true;
            preserveAt.${cfg.persistPath} = {
              commonMountOptions = [ "x-gvfs-hide" ];

              directories = mergeByKey "directory" (baseSystemDirectories ++ cfg.directories);
              files = allSystemFiles;

              users = mergedUsers;
            };
          };

          systemd.suppressedSystemUnits = lib.mkIf hasMachineId [ "systemd-machine-id-commit.service" ];

          systemd.services.sops-install-secrets = lib.mkIf hasSopsSecrets {
            after = [
              "preservation.target"
              "systemd-tmpfiles-setup.service"
            ];
          };

          fileSystems = lib.mkMerge [
            { ${cfg.persistPath}.neededForBoot = true; }
            (lib.mkIf cfg.wipeHome { "/home".neededForBoot = true; })
          ];
        })
      ];
    };
}
