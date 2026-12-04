{ self, lib, legacyPackages, ... }: let pname = "github-backup"; in {
  packages = lib.mapAttrs (system: { target, hash }: {
    ${pname} = let
      pkgs = legacyPackages.${system};
      version = "0.1.0";
      url = "https://github.com/BioniCosmos/${pname}/releases/download/v${version}/${pname}-${target}";
    in pkgs.runCommand
      "${pname}-${version}"
      { meta.mainProgram = pname; }
      "install -D ${pkgs.fetchurl { inherit url hash; }} $out/bin/${pname}";
  }) {
    x86_64-linux = {
      target = "linux-x86_64";
      hash = "sha256-4pfTiRvje25yAufN3hUCFT+j/iobUnpxFUr51yND7uk=";
    };
    aarch64-linux = {
      target = "linux-aarch64";
      hash = "sha256-Yuw4YJx6kI7jFKWpCej36RVM+bEAGvciP0nwINPb8OA=";
    };
    aarch64-darwin = {
      target = "macos-aarch64";
      hash = "sha256-P378pcUJYZcBr5qNCOe3fzouWoAVYo80uj2O5oAnIp8=";
    };
  };

  overlays.${pname} = final: prev:
    { ${pname} = self.packages.${prev.stdenv.hostPlatform.system}.${pname}; };

  nixosModules.${pname} = { lib, config, pkgs, ... }: with lib; {
    options.services.${pname} = {
      env = mkOption { type = types.anything; };
      schedule = mkOption {
        type = with types; nullOr (oneOf [ str (listOf str) ]);
        default = null;
      };
    };

    config = mkMerge [
      { nixpkgs.overlays = [ self.overlays.${pname} ]; }
      (let cfg = config.services.${pname}; in mkIf (cfg.schedule != null) {
        systemd.services.${pname} = {
          serviceConfig = {
            Type = "oneshot";
            ExecStart = getExe pkgs.${pname};
            ProtectProc = "invisible";
            ProcSubset = "pid";
            DynamicUser = true;
            CapabilityBoundingSet = "";
            UMask = 0077;
            ProtectHome = true;
            StateDirectory = "%N";
            CacheDirectory = "%N";
            PrivateDevices = true;
            PrivateIPC = true;
            PrivateUsers = true;
            ProtectHostname = true;
            ProtectClock = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            RestrictAddressFamilies = "none";
            RestrictNamespaces = true;
            PrivateBPF = true;
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            RestrictRealtime = true;
            SystemCallFilter = [ "@system-service" "~@privileged @resources" ];
            SystemCallErrorNumber = "EPERM";
            SystemCallArchitectures = "native";
          };
          environment = cfg.env;
          startAt = cfg.schedule;
        };
      })
    ];
  };
}
