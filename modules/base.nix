# NixOS settings shared by every NixOS host, physical or virtual.
# Hardware settings for the physical hosts are in common.nix.
# Boot, networking, filesystems, power and per-host services stay in
# hosts/<name>/configuration.nix.
{ config, pkgs, lib, inputs, ... }:

{
  # ------------------------------------------------------------------
  # Nix
  # ------------------------------------------------------------------
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "root" "jj" ];

    # Maintain devShells across the weekly GC (see below).
    keep-outputs = true;
    keep-derivations = true;
  };
  # Root fetches private flake inputs with a read-only GitHub token kept
  # out of this repo, in a file only root reads, holding one line:
  # `access-tokens = github.com=<token>`. `!include` skips a missing file.
  nix.extraOptions = ''
    !include /etc/nix/access-tokens.conf
  '';
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  # ------------------------------------------------------------------
  # Users — UID/GID are pinned to match the pre-NixOS Debian system on
  # melpomene so files on /krater and /data keep their owner without a
  # recursive chown.
  # ------------------------------------------------------------------
  users.mutableUsers = false;
  users.users.jj = {
    isNormalUser = true;
    uid = 1000;
    linger = true; # keep jj's systemd user manager running w/o login session
    description = "Johnathan Jenkins";
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
    # Read at each activation from a root-only file, so the hash stays out of
    # this public repo and out of the nix store. Provision on every host
    # before switching; a missing file only warns and leaves the account
    # passwordless (ssh keys still work):
    #   sudo sh -c 'mkpasswd -m yescrypt > /etc/nix/jj-passwd'
    #   sudo chmod 600 /etc/nix/jj-passwd
    # The file holds exactly one line. Rotate the login password at the same
    # time -- the previous hash remains in this repo's git history.
    hashedPasswordFile = "/etc/nix/jj-passwd";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMEx4/uo8PypcHv61UXAmevG4PQyl8nJFaMNCEpnTfgd jj@jsqr.org"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPb1qa4XbT57XCJeCKLrJ/jONoa0n8JECayRt7Ci/Di+ jj@melpomene"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE0J3rdyj727+hwrrtrA5FiZBciz5B8OpLTP3Tp0rNeJ jj@kalliope"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIrNADL8XrXMblYMuWEMHkYl8hf+m7SwvN3t/G9DIXH6 ShellFish@iPad-14022026"
    ];
  };
  users.groups.jj.gid = 1000;

  # Required if shell = zsh is set on a user
  programs.zsh.enable = true;

  # ------------------------------------------------------------------
  # nix-ld — install the runtime-loader ABI shim system-wide so the
  # stub-ld at /lib64/ld-linux-x86-64.so.2 is replaced with a real
  # nix-ld binary that reads NIX_LD / NIX_LD_LIBRARY_PATH from the
  # environment. Library policy (which libs each project gets) lives in
  # that project's flake.nix devShell, not here -- this enables the
  # *mechanism*, not the *libs*.
  # ------------------------------------------------------------------
  programs.nix-ld.enable = true;

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  # ------------------------------------------------------------------
  # Security
  # ------------------------------------------------------------------
  security.sudo.wheelNeedsPassword = true;

  # ------------------------------------------------------------------
  # Services
  # ------------------------------------------------------------------
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # GitHub's host key, for git over ssh where no interactive known_hosts
  # holds it, such as the nightly lock push.
  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  services.tailscale = {
    enable = true;
    useRoutingFeatures = "client";
    extraSetFlags = [ "--ssh=false" ];
  };

  # Monthly scrub: btrfs only detects checksum errors on read, so data that
  # is never read is never checked. On hosts with DUP metadata (mkfs default)
  # a scrub can repair metadata damage
  #
  # No fileSystems list: the module's default already folds mount points down
  # to one entry per unique device, so kalliope's seven subvolume mounts of
  # /dev/mapper/cryptroot become a single scrub; melpomene additionally
  # picks up /backup as a separate device
  services.btrfs.autoScrub.enable = true;

  # ------------------------------------------------------------------
  # Home Manager (system module). Each host sets home-manager.users.jj.
  # ------------------------------------------------------------------
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    extraSpecialArgs = { inherit inputs; };
  };

  # ------------------------------------------------------------------
  # System packages (kept lean — most tools come via Home Manager)
  # ------------------------------------------------------------------
  # nano is enabled by default via `programs.nano.enable`, so a fallback
  # editor is always available without listing one here.
  environment.systemPackages = with pkgs; [
    curl wget git
    htop btop lsof strace ncdu
    btrfs-progs compsize
    file unzip zip p7zip
  ];
}
