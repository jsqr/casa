{ config, pkgs, lib, unstable, ... }:

let
  # The NixOS hosts get this INI from services.llama-cpp; there is no
  # home-manager module, so render it with the same generator.
  llamaPresets = pkgs.writeText "llama-models.ini"
    (lib.generators.toINI { } (import ../lib/llama-presets.nix));
in
{
  imports = [ ./common.nix ];

  # username comes from common.nix; this host is the mac.
  home.homeDirectory = "/Users/jj";

  home.packages = [ unstable.claude-code pkgs.postgresql_18 pkgs.julia-mono ];

  # Sole GC on this host: Darwin has no NixOS module, so the weekly
  # system timer in modules/base.nix does not work here.
  nix.gc = {
    automatic = true;
    dates = "weekly";
  };
  launchd.agents.nix-gc.config.ProgramArguments = lib.mkForce [
    "${pkgs.nix}/bin/nix-collect-garbage"
    "--delete-older-than"
    "14d"
  ];

  programs.gh.enable = true;

  nixpkgs.overlays = [ (_: _: { llama-cpp = unstable.llama-cpp; }) ];

  # llama-server in router mode, matching the two NixOS hosts: same model
  # ids at 127.0.0.1:8080, so scripts/ask.py --local works here too.
  # pkgs.llama-cpp is the Metal build, already installed via packages.nix.
  launchd.agents.llama-cpp = {
    enable = true;
    config = {
      ProgramArguments = [
        "${pkgs.llama-cpp}/bin/llama-server"
        "--host"
        "127.0.0.1"
        "--port"
        "8080"
        "--models-preset"
        "${llamaPresets}"
        "--models-max"
        "4"
      ];
      EnvironmentVariables.LLAMA_CACHE =
        "${config.home.homeDirectory}/Library/Caches/llama.cpp";
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/llama-cpp.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/llama-cpp.log";
    };
  };

  # Settings come from home/common.nix, shared with kalliope; the binary is
  # Homebrew's, not Nix's.
  programs.ghostty = {
    enable = true;
    package = null;
  };

  # macOS has no Noctalia to hang the theme switch off. dark-mode-notify
  # registers for AppleInterfaceThemeChangedNotification, so this is
  # event-driven rather than a poll, and it runs the command once at startup and
  # on wake -- which is what gets a fresh login into the right mode.
  launchd.agents.dark-mode-notify = {
    enable = true;
    config = {
      ProgramArguments = [
        "${lib.getExe pkgs.dark-mode-notify}"
        "${lib.getExe config.casa.themeMode.package}"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/dark-mode-notify.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/dark-mode-notify.log";
    };
  };

  programs.zsh.envExtra = lib.mkBefore ''
    export HOMEBREW_PREFIX=/opt/homebrew
    export HOMEBREW_CELLAR=/opt/homebrew/Cellar
    export HOMEBREW_REPOSITORY=/opt/homebrew
  '';

  programs.zsh.profileExtra = ''
    # Prepend (not append) so Homebrew beats /usr/bin, which macOS's
    # path_helper front-loads via /etc/zprofile before this runs.
    # Order: Nix ends up first, then Homebrew, then system paths.
    for d in /opt/homebrew/sbin /opt/homebrew/bin; do
      [[ -d $d ]] && PATH="$d:$PATH"
    done
    for d in "$HOME/.nix-profile/bin" /nix/var/nix/profiles/default/bin; do
      [[ -d $d ]] && PATH="$d:$PATH"
    done
    export PATH
    typeset -U path
  '';
}
