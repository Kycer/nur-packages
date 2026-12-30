{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.lamco-rdp-server;
  configFile = format.generate "lamco-rdp-server.toml" settings;
  command = "${lib.getExe cfg.package} --dbus-service --config /etc/lamco-rdp-server/config.toml";
  format = pkgs.formats.toml { };
  host =
    if lib.hasInfix ":" cfg.listenAddress && !lib.hasPrefix "[" cfg.listenAddress
    then "[${cfg.listenAddress}]"
    else cfg.listenAddress;
  settings = lib.recursiveUpdate cfg.settings {
    server.listen_addr = "${host}:${toString cfg.port}";
  };
in
{
  options.services.lamco-rdp-server = {
    enable = lib.mkEnableOption "Lamco RDP Server for Wayland sessions";
    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Start the server with each Wayland graphical session.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../pkgs/lamco-rdp-server { };
      defaultText = lib.literalExpression "the lamco-rdp-server package from this repository";
      description = "Lamco RDP Server package to install.";
    };
    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "::";
      example = "127.0.0.1";
      description = "IPv4 or IPv6 address on which to listen for RDP connections.";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 3389;
      description = "RDP listening port.";
    };
    settings = lib.mkOption {
      type = format.type;
      default = { };
      example = {
        clipboard.enabled = false;
        audio.enabled = false;
      };
      description = ''
        Additional Lamco settings written to /etc/lamco-rdp-server/config.toml.
        Use listenAddress and port for server.listen_addr. Keep secrets out
        of this file because its contents are readable in the Nix store.
      '';
    };
    openFirewall = lib.mkEnableOption "opening the configured RDP port for TCP and UDP";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(cfg.settings ? server.listen_addr);
        message = "Use services.lamco-rdp-server.listenAddress and port to set server.listen_addr.";
      }
    ];

    environment.etc."lamco-rdp-server/config.toml".source = configFile;
    environment.systemPackages = [ cfg.package ];
    security.pam.services.lamco-rdp-server = { };

    # Route session bus activation through the same unit as manual starts.
    services.dbus.packages = [
      (pkgs.writeTextFile {
        name = "lamco-rdp-server-dbus";
        destination = "/share/dbus-1/services/io.lamco.RdpServer.service";
        text = ''
          [D-BUS Service]
          Name=io.lamco.RdpServer
          Exec=${command}
          SystemdService=lamco-rdp-server.service
        '';
      })
    ];

    systemd.user.services.lamco-rdp-server = {
      description = "Lamco RDP Server for Wayland";
      wantedBy = lib.optional cfg.autoStart "graphical-session.target";
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session-pre.target" ];
      unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
      restartTriggers = [ configFile ];
      # Keep the session PATH so clipboard transfers can find fusermount3.
      enableDefaultPath = false;
      serviceConfig = {
        Type = "dbus";
        BusName = "io.lamco.RdpServer";
        NotifyAccess = "main";
        ExecStart = command;
        Restart = "on-failure";
        RestartSec = 5;
        RestartPreventExitStatus = "69 77 78";
        UMask = "0077";
        LimitCORE = 0;
        KeyringMode = "private";
      };
    };

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ cfg.port ];
      allowedUDPPorts = [ cfg.port ];
    };
  };
}
