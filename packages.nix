{ pkgs, unstable }:

let
  # kristoff-it/zine: SSG for jsqr.github.io (jsqr.org). No nix package, so we
  # install the official prebuilt binaries (static musl on Linux, no
  # patching needed). On upstream release: bump version and all four hashes.
  zine-ssg = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "zine";
    version = "0.14.1";
    # One artifact per platform we deploy to: the Linux hosts and thalia.
    src = pkgs.fetchurl {
      url =
        let
          artifact = {
            x86_64-linux = "x86_64-linux-musl.tar.xz";
            aarch64-linux = "aarch64-linux-musl.tar.xz";
            x86_64-darwin = "x86_64-macos.zip";
            aarch64-darwin = "aarch64-macos.zip";
          }.${pkgs.stdenv.hostPlatform.system};
        in
        "https://github.com/kristoff-it/zine/releases/download/v${version}/${artifact}";
      hash = {
        x86_64-linux = "sha256-wExxjbafFgcW/Wx4FUZC6x6rC4QuctgOoFdlNA1cnb4=";
        aarch64-linux = "sha256-MBKCi0/MrulRyJu3ozQ6xJiSbnu40SRav05agdAoq9k=";
        x86_64-darwin = "sha256-XIbPrtj7napnI8XviA2T8JY22J10mgZEfvhMxIt+iy0=";
        aarch64-darwin = "sha256-D3zuHEnRj4BNJJWFczOfDILfzneLBOG9ZHj3Ji1G5xQ=";
      }.${pkgs.stdenv.hostPlatform.system};
    };
    # unzip is only needed for the macOS zip artifacts
    nativeBuildInputs = pkgs.lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      pkgs.unzip
    ];
    # The archives hold a bare `zine` file, not a directory, so the default
    # unpackPhase finds no source root; extract straight to stdout instead.
    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin
      case $src in
        *.zip) unzip -p $src zine > $out/bin/zine ;;
        *) tar -xJOf $src zine > $out/bin/zine ;;
      esac
      chmod 755 $out/bin/zine
      runHook postInstall
    '';
    meta = with pkgs.lib; {
      description = "Fast, scalable, flexible static site generator written in Zig";
      homepage = "https://github.com/kristoff-it/zine";
      license = licenses.mit;
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      mainProgram = "zine";
    };
  };
in

with pkgs; [
  # CLI tools
  # aspellWithDicts wraps the binary so it can find its dictionaries
  (aspellWithDicts (d: [ d.en ]))
  btop
  choose
  fastfetch
  gum
  jless
  delta
  duf
  duckdb
  dust
  dvc
  fd
  fortune
  fx
  git-extras
  glow
  gnumake
  htop
  hyperfine
  jq
  just
  llama-cpp
  miller
  mosh
  pandoc
  poppler-utils
  procs
  rclone
  ripgrep
  ruff
  rustlings
  sd
  telescope
  tealdeer
  tomlq
  typst
  yq
  uv
  weechat
  xh
  zine-ssg
  # Language servers
  haskell-language-server
  nil
  python3Packages.python-lsp-server
  tinymist
  zls
  # Toolchain managers / runtimes
  # Bare ghc: libraries come from cabal per project, not a global package db.
  # HLS's bundled ormolu can't parse cabal-version 3.16, so `cabal init` new
  # projects with --cabal-version=3.12 or format-on-save errors.
  cabal-install
  ghc
  hlint
  julia-bin
  nodejs_22
  python314
  rustup
  zig
] ++ [
  unstable.pi-coding-agent
  unstable.pyrefly
]
# unstable.mistral-vibe dropped: vibe-rs 3.1.0 fails (aws-lc-sys finds no system AWS-LC).
