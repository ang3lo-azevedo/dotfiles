{
  description = "NixOS systems and tools by ang3lo-azevedo";

  inputs = {
    # Recheck audacity, khal, networkminer, bulk_extractor and semgrep after every nixpkgs update
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    nixpkgs-unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    # Last nixpkgs with fuse2, still needed by memprocfs' FUSE mount.
    # Drop once dmatools' memprocfs builds against fuse3.
    nixpkgs-eol = {
      url = "github:NixOS/nixpkgs/3a32588c117116d2bf0edc33915981398fab2b00";
    };

    nixpkgs-stable = {
      url = "github:nixos/nixpkgs/nixos-26.05";
    };

    ang3lo-nur = {
      url = "github:ang3lo-azevedo/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # GTA VI natively over patched RADV. Hosted on Radicle, fetched from a seed's git mirror
    pengvin = {
      url = "git+https://iris.radicle.network/z2K8fticzSEZb5PF9YDFk2GHY3V3b.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    th3m1ghtyduck-nur = {
      url = "github:th3m1ghtyduck/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs-xr = {
      url = "github:nix-community/nixpkgs-xr";
    };

    dmatools = {
      url = "github:tie-infra/dmatools";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    proxmox-nixos = {
      url = "github:SaumonNet/proxmox-nixos";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Only its lib is used
    nix-wrapper-modules = {
      url = "github:nix-community/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Has no nixpkgs input of its own (uses the host pkgs), so no follows
    nixCats.url = "github:BirdeeHub/nixCats-nvim";

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-filter-bypass = {
      url = "github:v1ktorrr0x/antigravity-filter-bypass";
      flake = false;
    };

    nixvirt = {
      url = "github:AshleyYakeley/NixVirt";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned to v0.3.10 for v4l2loopback compatibility
    gaze = {
      url = "github:GunduLabs/gaze/v0.3.10";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    horizon = {
      url = "github:forge-sa/Horizon-NixOS/df1e6e67fae3603e7ef1845589941313d162b353";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # cpak: rootless per-app sandboxes, used for the upstream Bottles build
    cpak = {
      url = "github:Containerpak/cpak/v2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # libfprint fork for EgisTec support
    libfprint-src = {
      url = "github:TenSeventy7/libfprint-egismoc-sdcp";
      flake = false;
    };

    samsung-galaxy-book-linux-fixes = {
      url = "github:ang3lo-azevedo/samsung-galaxy-book-linux-fixes";
      flake = false;
    };

    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    # bambu-studio-bin
    xddxdd-nur = {
      url = "github:xddxdd/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    helium-browser = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # apple-emoji
    berberman = {
      url = "github:berberman/flakes";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "github:osipog/nix-firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      # FIXME: drop once 4evy/nixcord updates external-launcher.patch for sunbird 2026-12-26
      url = "github:4evy/nixcord/7b3f325469b8e8385546fdc6a3d4d7d43b101dea";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pear Desktop (formerly youtube-music)
    pear-desktop = {
      url = "github:h-banii/youtube-music-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Sonata: Tauri/Rust multi-source music player, ships its own flake
    sonata = {
      url = "github:MehmetCanWT/sonata";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    affinity-nix = {
      url = "github:mrshmllow/affinity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    photogimp = {
      url = "github:Diolinux/PhotoGIMP/3.0";
      flake = false;
    };

    pwndbg = {
      url = "github:pwndbg/pwndbg";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # QRookie
    glaumar_repo = {
      url = "github:glaumar/nur";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Playtorrio v2
    custom-packages = {
      url = "github:Rishabh5321/custom-packages-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    };

    nirinit = {
      url = "github:amaanq/nirinit";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Keep in sync with modules/system/binary-cache.nix
  nixConfig = {
    extra-substituters = [
      "https://ang3lo.cachix.org"

      "https://nix-community.cachix.org"

      # nix-cachyos-kernel. The old attic.xuyh0120.win endpoint and its key EeAUQ+...
      # were compromised on 2026-10-15 (#110) and must not be trusted
      "https://cache.lantian.pub/lantian"

      "https://cache.saumon.network/proxmox-nixos"

      "https://berberman.cachix.org"

      "https://nix-gaming.cachix.org"

      # The CachyOS kernel in use (hosts/pc-angelo) and proton-cachyos
      "https://nyx-cache.chaotic.cx"
    ];
    extra-trusted-public-keys = [
      "ang3lo.cachix.org-1:RckESjXE0fJr+FTfC4akKPi3+EBgpyPQLmZU23N4y3E="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "proxmox-nixos:D9RYSWpQQC/msZUWphOY2I5RLH5Dd6yQcaHIuug7dWM="
      "berberman.cachix.org-1:UHGhodNXVruGzWrwJ12B1grPK/6Qnrx2c3TjKueQPds="
      "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
      "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    ];
    # Some deps pull in packages unsupported on the host platform (e.g. pypy on 32-bit)
    allowUnsupportedSystem = true;
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-stable,
    disko,
    agenix,
    home-manager,
    lanzaboote,
    nix-cachyos-kernel,
    zen-browser,
    helium-browser,
    nix-vscode-extensions,
    spicetify-nix,
    pre-commit-hooks,
    ...
  } @ inputs: let
    inherit (nixpkgs) lib;

    mkNixosSystem = {
      system,
      modules,
      specialArgs,
      nixpkgsObj ? nixpkgs,
    }:
      nixpkgsObj.lib.nixosSystem {
        inherit system modules specialArgs;
      };

    mkHostConfig = {
      stdenv,
      hostname,
      modules ? [],
    }: {
      system = stdenv.hostPlatform.system;
      specialArgs = {inherit inputs;};
      modules =
        [
          {
            networking.hostName = hostname;
            nixpkgs.config.allowUnsupportedSystem = true;
          }
        ]
        ++ (lib.optional (builtins.pathExists ./hosts/${hostname}/disko.nix) (
          import ./hosts/${hostname}/disko.nix
        ))
        ++ (lib.optional (builtins.pathExists ./hosts/${hostname}/disko.nix) disko.nixosModules.disko)
        ++ [
          ./hosts/${hostname}/configuration.nix

          agenix.nixosModules.default
        ]
        ++ modules;
    };

    sharedNixpkgsConfig = {
      allowUnfree = true;
      allowBroken = true;
      permittedInsecurePackages = [
        "electron-39.8.10"
        "ventoy-1.1.18"
        "sidequest-1.4.2"
      ];
      problems.handlers = {
        "gtk+".broken = "warn";
        # FIXME: drop once sphinx or python312 users (binaryninja-personal, ist-fenix-auto-enroller) update
        sphinx.unsupportedPython = "warn";
      };
    };

    sharedOverlays = [
      nix-cachyos-kernel.overlays.pinned
      (_: prev: {
        stable = import nixpkgs-stable {
          system = prev.stdenv.hostPlatform.system;
          config = {
            allowUnfree = true;
          };
        };
      })
      (import ./overlays/python-packages.nix)
      (import ./overlays/build-fixes.nix)
      (import ./overlays/android-studio-local-build.nix)
      (import ./overlays/appimage-local-build.nix)
      inputs.firefox-addons.overlays.default
      (import ./overlays/firefox-addons.nix)
      inputs.nix-vscode-extensions.overlays.default
      inputs.antigravity-nix.overlays.default
      inputs.dmatools.overlays.default
      (
        _: prev:
          {
            xr = inputs.nixpkgs-xr.packages."x86_64-linux";
            glaumar_repo = inputs.glaumar_repo.legacyPackages."x86_64-linux";
            xddxdd = inputs.xddxdd-nur.legacyPackages."x86_64-linux";
          }
          // (import ./pkgs {
            pkgs = prev;
            inherit inputs;
          })
      )
      (import ./overlays/local-builds.nix)
      (_: prev: {
        unstable = prev;
      })
    ];

    pc-angelo-config = mkHostConfig {
      stdenv = nixpkgs.legacyPackages.x86_64-linux.stdenv;
      hostname = "pc-angelo";
      modules = [
        {
          nixpkgs = {
            config = sharedNixpkgsConfig;
            overlays = sharedOverlays;
          };
        }

        lanzaboote.nixosModules.lanzaboote
      ];
    };

    mkServerConfig = hostname:
      (mkHostConfig {
        stdenv = nixpkgs-stable.legacyPackages.x86_64-linux.stdenv;
        inherit hostname;
      })
      // {
        nixpkgsObj = nixpkgs-stable;
      };
  in {
    nixosConfigurations = {
      pc-angelo = mkNixosSystem pc-angelo-config;

      # Homelab servers stay on stable
      proxmox-vm = mkNixosSystem (mkServerConfig "proxmox-vm");
      toshiba-laptop = mkNixosSystem (mkServerConfig "toshiba-laptop");
    };

    homeConfigurations."ang3lo" = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        config = sharedNixpkgsConfig;
        overlays = sharedOverlays;
      };
      extraSpecialArgs = {
        inherit
          inputs
          zen-browser
          helium-browser
          nix-vscode-extensions
          spicetify-nix
          ;
      };
      modules = [
        ./home/ang3lo/home.nix
      ];
    };

    packages.x86_64-linux = import ./pkgs {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        config = {
          allowUnfree = true;
          permittedInsecurePackages = [
            "electron-39.8.10"
          ];
        };
        overlays = [
          (import ./overlays/python-packages.nix)
          (import ./overlays/build-fixes.nix)
        ];
      };
      inherit inputs;
    };

    checks.x86_64-linux = {
      pre-commit-check = pre-commit-hooks.lib.x86_64-linux.run {
        src = ./.;
        hooks = {
          alejandra = {
            enable = true;
            excludes = [".*generated\\.nix$"];
          };
          deadnix = {
            enable = true;
            excludes = [".*generated\\.nix$"];
          };
          statix.enable = true;
          shellcheck.enable = true;
          shfmt.enable = true;
          gitleaks.enable = true;
        };
      };
    };

    devShells.x86_64-linux = {
      default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
        inherit (self.checks.x86_64-linux.pre-commit-check) shellHook;
        buildInputs = self.checks.x86_64-linux.pre-commit-check.enabledPackages;
      };
      android = import ./shells/android.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };
    };

    formatter.x86_64-linux = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
      pkgs.writeShellApplication {
        name = "alejandra";
        runtimeInputs = [pkgs.alejandra];
        text = ''exec alejandra --exclude './pkgs/_sources/generated.nix' "$@"'';
      };
  };
}
