# groundloop.law

groundloop.law is a static site, and the name of the services behind it.
Both live in the private repo `github.com/jsqr/groundloop.law` (local
checkout `~/jsqr/groundloop.law`), whose README says what runs where.
The site is served from polyhymnia with Caddy; the ashokan services run
on melpomene.

## Getting the repo to the hosts

1. `flake.nix` input `groundloop` (`github:jsqr/groundloop.law`), a flake
   following casa's nixpkgs; `flake.lock` pins it, and pins its own input
   `groundloop/ashokan`.
2. melpomene imports its `nixosModules.melpomene`; polyhymnia imports its
   `nixosModules.polyhymnia` from `hosts/polyhymnia/web.nix`, which keeps
   Caddy's email and firewall ports.
3. Root fetches the private repos with a read-only GitHub token in
   `/etc/nix/access-tokens.conf`, mode 600, which `modules/base.nix`
   includes into nix.conf. jj's `nix flake update` uses jj's own token
   in `~/.config/nix/nix.conf`.

## Publishing a change

Commit and push in `~/jsqr/groundloop.law`. Then either:

- Wait. melpomene runs `nix flake update` nightly between 04:00 and 04:45,
  then `nix flake update groundloop/ashokan`, and pushes the new lock.
  polyhymnia pulls casa and rebuilds between 05:30 and 06:00.
- Don't wait. In casa, run `just groundloop` (updates the `groundloop`
  and `groundloop/ashokan` lock entries), commit and push `flake.lock`. Then on the
  host, pull casa and run `just switch`.

## Rolling back

Revert the commit in `groundloop.law` and publish as above. Pinning an
older revision in `flake.lock` alone does not hold: the nightly
`nix flake update` moves it back to the head of `main`.
