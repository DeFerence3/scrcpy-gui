# NixOS module: programs.scrcpy-gui. The flake passes in mkPackages, which
# builds the app with the system's own nixpkgs.
{ mkPackages }:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.scrcpy-gui;
in
{
  options.programs.scrcpy-gui = {
    enable = lib.mkEnableOption "scrcpy-gui, a tray app for mirroring and browsing Android devices";

    package = lib.mkOption {
      type = lib.types.package;
      default = (mkPackages pkgs).scrcpy-gui;
      defaultText = lib.literalMD "scrcpy-gui built with the system's nixpkgs";
      description = "The scrcpy-gui package to install.";
    };

    autostart = lib.mkEnableOption ''
      starting scrcpy-gui hidden in the tray with the graphical session
      (a systemd user service on graphical-session.target)
    '';
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # adb needs no udev rules or group: systemd's built-in uaccess rules give
    # the logged-in user access to Android devices.

    systemd.user.services.scrcpy-gui = lib.mkIf cfg.autostart {
      description = "scrcpy-gui tray app";
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" "tray.target" ];
      wantedBy = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} --startup";
        Restart = "on-failure";
      };
    };
  };
}
