# Caddy on polyhymnia. The sites it serves come from the groundloop
# input's module.
{ inputs, ... }:

{
  imports = [ inputs.groundloop.nixosModules.polyhymnia ];

  services.caddy = {
    enable = true;
    email = "jj@jsqr.org";
  };

  # UDP 443 is HTTP/3.
  networking.firewall.allowedTCPPorts = [ 80 443 ];
  networking.firewall.allowedUDPPorts = [ 443 ];
}
