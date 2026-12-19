# soju IRC bouncer on polyhymnia, tailnet-only. TLS terminates with the
# node's Tailscale certificate (Let's Encrypt for the ts.net name), the same
# pattern as melpomene's postgres-tls.nix: clients on the tailnet verify
# against the public CAs. Users are created at runtime with sojudb (deploy
# note at the bottom), so no password ever enters the nix store.
{ config, lib, pkgs, ... }:

let
  hostName = "polyhymnia.xantu-ghost.ts.net";
  tlsDir = "/var/lib/soju/tls";
in
{
  # The module defaults to DynamicUser; a fixed account lets sojudb (offline
  # user creation) and the cert renewal below chown files consistently,
  # exactly like postgres on melpomene.
  users.users.soju = {
    isSystemUser = true;
    group = "soju";
    home = "/var/lib/soju";
  };
  users.groups.soju = { };

  services.soju = {
    enable = true;
    inherit hostName;
    # Halloy's docs strongly recommend db over the module's default fs:
    # fs/memory break IRCv3 chathistory and reactions.
    messageStoreDriver = "db";
    tlsCertificate = "${tlsDir}/polyhymnia.crt";
    tlsCertificateKey = "${tlsDir}/polyhymnia.key";
    # Explicit db path so sojudb -config works from any directory; the
    # default is ./soju.db relative to the daemon's working directory.
    extraConfig = "db sqlite3 /var/lib/soju/soju.db";
  };

  systemd.services.soju.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = "soju";
    Group = "soju";
  };

  # sojudb (offline user/db management) is not on PATH — the module only
  # wraps sojuctl. This wrapper injects the generated config the same way,
  # so user creation is just: sudo -u soju sojudb create-user jsqr -admin
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "sojudb" ''
      exec ${config.services.soju.package}/bin/sojudb -config ${config.services.soju.configFile} "$@"
    '')
  ];

  # Listen is :6697 on all interfaces; the firewall gates it to the tailnet,
  # the same pattern as melpomene's postgres.
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 6697 ];

  # Certificate issuance and renewal, mirroring postgres-tailscale-cert.
  systemd.services.soju = {
    wants = [ "soju-tailscale-cert.service" ];
    after = [ "soju-tailscale-cert.service" ];
  };
  systemd.services.soju-tailscale-cert = {
    description = "Tailscale certificate for soju TLS";
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = 60;
    };
    path = [ pkgs.tailscale pkgs.coreutils pkgs.systemd ];
    script = ''
      set -euo pipefail
      mkdir -p ${tlsDir}
      # At boot tailscaled starts before it is connected.
      tailscale wait --timeout=30s
      tailscale cert --cert-file ${tlsDir}/polyhymnia.crt --key-file ${tlsDir}/polyhymnia.key \
        ${hostName}
      chown -R soju:soju ${tlsDir}
      chmod 600 ${tlsDir}/polyhymnia.key
      # soju reloads the certificate on HUP; before a first start there is
      # nothing to reload.
      if systemctl is-active --quiet soju.service; then
        systemctl reload soju.service
      fi
    '';
  };
  systemd.timers.soju-tailscale-cert = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };
}

# Deploy, after the first rebuild on polyhymnia:
#   sudo systemctl stop soju
#   sudo -u soju sojudb create-user jsqr -admin   # prompts for the password
#   sudo systemctl start soju
# then put the same password in ~/.config/halloy/soju-password on kalliope
# (chmod 600) and in weechat's /secure store.
