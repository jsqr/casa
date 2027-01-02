{ pkgs, unstable }:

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
  # SSG for jsqr.github.io (jsqr.org); its justfile calls bare zola
  zola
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
