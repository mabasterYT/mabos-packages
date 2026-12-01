# mabos-packages

MabOS's own Nix packages: programs MabOS on NixOS needs that nixpkgs lacks or has in another
version, and the binary cache they are built into.

| Package | What |
|---|---|
| `strata` | [Strata](https://github.com/lgse/strata), MabOS's file manager: the upstream release made to run on NixOS, with its file chooser portal |
| `helium` | [Helium](https://github.com/imputnet/helium-linux), a Chromium-based browser: the upstream AppImage |
| `freshgram` | [freshGram](https://github.com/Snowy-Fluffy/freshGram), a Telegram fork: the upstream build in an FHS environment (patching the binary breaks it) |
| `spotifast` | [Spotifast](https://github.com/crmne/spotifast), a light Spotify client (Rust, egui), from its own flake built with this nixpkgs (its window needs the system's glibc) |
| `recomplauncher` | [RecompLauncher](https://github.com/elripalda/RecompLauncher), a launcher for recompiled PC ports of console games, from its own flake at a release tag built with this nixpkgs (it runs in Steam's runtime environment) |
| `millennium` | [Millennium](https://github.com/SteamClientHomebrew/Millennium), Steam's modding framework, from its own Nix files with the tag's source, built with this flake's NixOS 26.05 (Steam's container gets the system's libstdc++, too old for Millennium's own unstable build) |
| `gtk4-mabos` | nixpkgs' GTK 4 with MabOS's live reload of the user's `gtk.css` (open windows follow a theme switch; the patch comes from the Arch package [mabos-gtk4](https://github.com/mabasterYT/mabos-gtk4)). Same name as nixpkgs' own, so MabOS puts it in place of the system's GTK 4 in built programs (`system.replaceDependencies`); `original` names the GTK it is made from. GTK 3 needs no patch: MabOS switches its GTK theme instead |

This flake's `nixpkgs` (NixOS 26.05) is MabOS's base as well: MabOS's `nixpkgs` follows it, so
what is built here matches the system exactly (Millennium's libstdc++, the GTK 4 it replaces). Moving
MabOS to a newer 26.05 is `nix flake update nixpkgs` here, then `nix flake update mabos-packages`
in MabOS once the cache has it.

MabOS takes them through `overlays.default` (which also gives `millennium-steam`, the system's
Steam with Millennium) and doesn't override this flake's inputs, so its machines get exactly what the
cache holds.

## The cache

The `cache` release holds a Nix binary cache as files (`nix-cache-info`, a `.narinfo` per package
and its `.nar.xz`), signed with MabOS's key. MabOS machines use it after cache.nixos.org:

```
extra-substituters = https://github.com/mabasterYT/mabos-packages/releases/download/cache
extra-trusted-public-keys = mabos-cache-1:8tNp94HPkSJP6/lZpxfUms/743SFz1TsBPqET0sLuG0=
```

`.github/workflows/build.yml` runs `scripts/push.sh` on every push, every six hours and by hand: it
builds the flake's `cache` output and uploads, signed, only the paths neither cache.nixos.org nor
the release has. It holds packages only, never a machine's system or settings. The secret key is the
repository secret `MABOS_CACHE_KEY`.

## Millennium updates

Steam updates itself outside Nix, and an older Millennium can stop loading in a newer Steam, which
then starts without it. `.github/workflows/millennium.yml` checks Millennium's latest stable release
daily (and by hand); when it is newer than the pin it moves both Millennium inputs to it, builds it,
commits and starts the cache build. MabOS's machines get it when MabOS's `mabos-packages` input moves.

`millennium-steam` gives Millennium's library to Steam's container by the FHS environment's `/usr`
(`MILLENNIUM_RUNTIME_PATH_X64=/usr/lib64/libmillennium_x64.so`): its loader prefixes `/run/host`,
and the container has `/run/host/usr` but not `/run/host/nix`.

## The program index

The `index` release holds what Settings › Apps › Programs and `mabos package` search offline:
`index.json.gz` (every program nixos-unstable can install now, the snapshot it comes from, its
version, description and whether it is unfree) and `versions.json.gz` (each program's versions over
time and the snapshot each came from, for picking another version). `.github/workflows/index.yml`
runs `scripts/index.py` daily; the history starts the day the index did.
