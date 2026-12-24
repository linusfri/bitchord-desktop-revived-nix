# bitchord-desktop-revived-nix

Nix flake that builds [BitChord Desktop Revived](https://github.com/Bntagaaa/BitChord-Desktop-Revived) from source.

Supported systems: `x86_64-linux`.

## Try it without installing

```sh
nix run github:linusfri/bitchord-desktop-revived-nix
```

## Add the flake input

In your `flake.nix`:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    bitchord = {
      url = "github:linusfri/bitchord-desktop-revived-nix";
      # Optional: reuse your nixpkgs instead of the pinned one.
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

## NixOS

Pass the package directly:

```nix
{
  outputs = { nixpkgs, bitchord, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        ({ pkgs, ... }: {
          environment.systemPackages = [
            bitchord.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        })
      ];
    };
  };
}
```

Or use the overlay, which adds `pkgs.bitchord-desktop-revived`:

```nix
{
  outputs = { nixpkgs, bitchord, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        ({ pkgs, ... }: {
          nixpkgs.overlays = [ bitchord.overlays.default ];
          environment.systemPackages = [ pkgs.bitchord-desktop-revived ];
        })
      ];
    };
  };
}
```

## Home Manager

Standalone Home Manager:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bitchord = {
      url = "github:linusfri/bitchord-desktop-revived-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, bitchord, ... }: {
    homeConfigurations.my-user = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        ({ pkgs, ... }: {
          home.packages = [
            bitchord.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        })
      ];
    };
  };
}
```

When Home Manager runs as a NixOS module, add the same `home.packages` entry inside `home-manager.users.<name>`, and make `bitchord` available through `specialArgs` / `extraSpecialArgs` or the overlay.

## Imperative profile install

```sh
nix profile install github:linusfri/bitchord-desktop-revived-nix
```

## Updating

Update the pinned version in your system flake:

```sh
nix flake update bitchord
```

## Maintainer: bumping the upstream version

```sh
nix develop -c update-version          # latest GitHub release
nix develop -c update-version 1.11.0   # specific release
```

This updates `package.nix` and regenerates `deps.json`.
