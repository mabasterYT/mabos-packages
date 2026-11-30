{
  description = "MabOS's own Nix packages, and the binary cache they are built into";

  # Each package is pinned here; MabOS takes them as they are (it doesn't override these inputs),
  # so its machines get exactly what the cache holds
  inputs = {
    # MabOS's base too: its system takes this nixpkgs (inputs.nixpkgs.follows), so everything built
    # here, GTK in place of the system's above all, matches the system exactly
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Millennium, Steam's modding framework: its own Nix package. Its Nix files build an older
    # commit than the tag, so the tag's own source is a separate input
    millennium = {
      url = "github:SteamClientHomebrew/Millennium/v3.6.3?dir=packages/nix";
      inputs.millennium-src.follows = "millennium-src";
    };
    millennium-src = {
      url = "github:SteamClientHomebrew/Millennium/v3.6.3";
      flake = false;
    };
    # Spotifast, a light Spotify client: its own flake, built with this nixpkgs (its window draws
    # through the system's graphics driver, which needs the system's glibc; MabOS's is this one)
    spotifast = {
      url = "github:crmne/spotifast/v0.17.3";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, millennium, spotifast, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      packages = {
        strata = pkgs.callPackage ./pkgs/strata { };
        helium = pkgs.callPackage ./pkgs/helium { };
        freshgram = pkgs.callPackage ./pkgs/freshgram { };
        # Soloist plays through pipewire-pulse when it has libpulse, which ignores the route
        # Spotifast names for it, so its equalizer and visualizers got no sound: the route's sink as
        # PULSE_SINK and its stream held at unity with PULSE_PROP (the core of upstream's open
        # crmne/spotifast#1351), and the level Soloist reports for a stream it opens answered for
        # 8 s instead of 2 (through pipewire-pulse it came about 4 s after resuming, and the volume
        # jumped to 100%)
        spotifast = spotifast.packages.${system}.default.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./pkgs/spotifast/soloist-pulse-sink.patch ];
        });
        inherit (pkgs.callPackage ./pkgs/gtk { }) gtk4-mabos;
        # Built with this flake's nixpkgs (NixOS 26.05, as MabOS), not Millennium's own unstable one:
        # Steam's client runs in its own container (Steam Runtime 3), which gets the system's
        # libstdc++; built with unstable's newer GCC, Millennium wanted a newer one and never loaded
        # (GLIBCXX_3.4.36 not found). bun comes from Millennium's pin, which its node modules'
        # hash depends on.
        millennium = pkgs.callPackage "${millennium}/millennium.nix" {
          millennium-src = inputs.millennium-src;
          inherit (millennium.inputs.nixpkgs-bun.legacyPackages.${system}) bun;
        };
      };
    in
    {
      packages.${system} = packages // {
        # What the workflow builds into the cache
        cache = pkgs.linkFarmFromDrvs "mabos-packages" (builtins.attrValues packages);
      };

      # For MabOS's pkgs: the packages, and the system's Steam with Millennium in it
      overlays.default = final: prev: packages // {
        millennium-steam = final.callPackage "${millennium}/steam.nix" {
          inherit (packages) millennium;
          # In Steam's container Millennium's loader looks for its library under /run/host + the
          # path it is given; /run/host/nix isn't there, so it is given through the FHS
          # environment's /usr, which the container has at /run/host/usr (a link into /nix/store,
          # which it sees). The profile runs after the package's own variables, so it wins.
          extraProfile = ''
            export MILLENNIUM_RUNTIME_PATH_X64=/usr/lib64/libmillennium_x64.so
          '';
        };
      };
    };
}
