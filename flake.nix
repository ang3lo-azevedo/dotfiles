{
  description = "NixOS systems and tools by ang3lo-azevedo";

  inputs = {
    # Check after every nixpkgs update (audacity, khal, networkminer, bulk_extractor, semgrep build again).
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    nixpkgs-unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };

    # Last nixpkgs that still ships EOL packages our deps need: fuse2 (memprocfs'
    # FUSE mount). Drop this pin once dmatools' memprocfs builds against fuse3.
    nixpkgs-eol = {
      url = "github:NixOS/nixpkgs/3a32588c117116d2bf0edc33915981398fab2b00";
    };

    # Latest stable branch of nixpkgs, used for version rollback
    nixpkgs-stable = {
      url = "github:nixos/nixpkgs/nixos-26.05";
    };

    ang3lo-nur = {
      url = "github:ang3lo-azevedo/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    th3m1ghtyduck-nur = {
      url = "github:th3m1ghtyduck/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nixpkgs-xr
    nixpkgs-xr = {
      url = "github:nix-community/nixpkgs-xr";
    };

    # dmatools (MemProcFS packaging)
    dmatools = {
      url = "github:tie-infra/dmatools";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Disko (disk partitioning tool)
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Proxmox VE on NixOS modules/overlay
    proxmox-nixos = {
      url = "github:SaumonNet/proxmox-nixos";
    };

    # Input for Agenix (for managing secrets)
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Home Manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Module-system wrapper builder: declares env/flags wrappers as options
    # instead of hand-rolled symlinkJoin + wrapProgram. Only its lib is used.
    nix-wrapper-modules = {
      url = "github:nix-community/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Reproducible neovim: plain-Lua config with nix-pinned plugins and LSPs.
    # Declares no nixpkgs input of its own (it uses the host pkgs), so no follows.
    nixCats.url = "github:BirdeeHub/nixCats-nvim";

    # Antigravity (Google Antigravity packaging)
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Antigravity safety-filter lifecycle hook plugin
    # https://github.com/v1ktorrr0x/antigravity-filter-bypass
    antigravity-filter-bypass = {
      url = "github:v1ktorrr0x/antigravity-filter-bypass";
      flake = false;
    };

    # NixVirt (declarative libvirt domains)
    nixvirt = {
      url = "github:AshleyYakeley/NixVirt";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Gaze facial authentication (pinned to v0.3.10 for v4l2loopback compatibility)
    gaze = {
      url = "github:GunduLabs/gaze/v0.3.10";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Horizon launcher (Minecraft Java rewritten in Rust)
    horizon = {
      url = "github:forge-sa/Horizon-NixOS/df1e6e67fae3603e7ef1845589941313d162b353";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # cpak: rootless per-app sandboxes, used for the upstream Bottles build
    cpak = {
      url = "github:Containerpak/cpak/v2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Impermanence
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Stylix (styling tool)
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Libfprint fork for EgisTec support
    libfprint-src = {
      url = "github:TenSeventy7/libfprint-egismoc-sdcp";
      flake = false;
    };

    # Samsung Galaxy Book Linux fixes repository
    samsung-galaxy-book-linux-fixes = {
      url = "github:ang3lo-azevedo/samsung-galaxy-book-linux-fixes";
      flake = false;
    };

    # CachyOS Kernel (x86-64-v3 build for pc-angelo)
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    # xddxdd's NUR packages (bambu-studio-bin and others)
    xddxdd-nur = {
      url = "github:xddxdd/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Zen Browser
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    # Input for Helium Browser
    helium-browser = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Berberman's flakes (for apple-emoji)
    berberman = {
      url = "github:berberman/flakes";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Nix Firefox Add-ons
    firefox-addons = {
      url = "github:osipog/nix-firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Nix VSCode extensions
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Nixcord (Discord clients configs for NixOS/Home Manager)
    nixcord = {
      url = "github:4evy/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Spicetify Nix (Spotify customizer)
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Pear Desktop (formerly youtube-music)
    pear-desktop = {
      url = "github:h-banii/youtube-music-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Input for Affinity Designer/Photo/Publisher NixOS/Home Manager modules
    affinity-nix = {
      url = "github:mrshmllow/affinity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # PhotoGIMP assets and config
    photogimp = {
      url = "github:Diolinux/PhotoGIMP/3.0";
      flake = false;
    };

    # Pwndbg
    pwndbg = {
      url = "github:pwndbg/pwndbg";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # For QRookie
    glaumar_repo = {
      url = "github:glaumar/nur";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Custom package set with Playtorrio v2
    custom-packages = {
      url = "github:Rishabh5321/custom-packages-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Steam config for managing launch options and compatibility tools
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Gaming packages, modules, and tools
    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Chaotic Nyx
    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    };

    # Nirinit
    nirinit = {
      url = "github:amaanq/nirinit";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pre-commit hooks for Nix
    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Lanzaboote for Secure Boot support
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Flake binary caches (keep in sync with modules/system/binary-cache.nix)
  nixConfig = {
    extra-substituters = [
      # Personal cache, custom packages and full system closure
      "https://ang3lo.cachix.org"

      # Official cache for community flakes (home-manager, disko, impermanence, stylix)
      "https://nix-community.cachix.org"

      # Lantian's cache for the nix-cachyos-kernel x86-64-v3 build. Moved here with a new
      # key after the 2026-10-15 server compromise (#110): the old attic.xuyh0120.win
      # endpoint and its key EeAUQ+... are dead and must not be trusted
      "https://cache.lantian.pub/lantian"

      # Proxmox NixOS cache (pre-compiled guest agents and VM tools)
      "https://cache.saumon.network/proxmox-nixos"

      # Berberman cache (apple-emoji, fcitx5 themes, nvfetcher)
      "https://berberman.cachix.org"

      # Cache for nix-gaming packages (wine, lutris, etc.)
      "https://nix-gaming.cachix.org"

      # Chaotic-Nyx: the CachyOS kernel in use (hosts/pc-angelo) and proton-cachyos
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
    # Allow evaluation of packages that are not available for the detected host
    # platform (e.g. pypy on 32-bit). This makes flake builds accept unsupported
    # packages. Remove to prefer stricter checks.
    allowUnsupportedSystem = true;
  };

  # The outputs of the flake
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

    # Helper function to generate a NixOS system configuration
    mkNixosSystem = {
      system,
      modules,
      specialArgs,
      nixpkgsObj ? nixpkgs,
    }:
      nixpkgsObj.lib.nixosSystem {
        inherit system modules specialArgs;
      };

    # Helper function to generate a reusable host configuration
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

          # Agenix for secrets management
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
      problems.handlers."gtk+".broken = "warn";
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

    # Configuration for pc-angelo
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

        # Lanzaboote for Secure Boot
        lanzaboote.nixosModules.lanzaboote
      ];
    };

    # Helper to generate stable server configs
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
      # NixOS configuration for pc-angelo
      pc-angelo = mkNixosSystem pc-angelo-config;

      # NixOS configurations for homelab servers (using stable LTS)
      proxmox-vm = mkNixosSystem (mkServerConfig "proxmox-vm");
      toshiba-laptop = mkNixosSystem (mkServerConfig "toshiba-laptop");
    };

    # Standalone Home Manager configuration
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

    # Expose the local packages so flakes can reference them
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

    # Pre-commit checks
    checks.x86_64-linux = {
      pre-commit-check = pre-commit-hooks.lib.x86_64-linux.run {
        src = ./.;
        hooks = {
          # Format Nix code
          alejandra = {
            enable = true;
            excludes = [".*generated\\.nix$"];
          };
          # Check for missing or unused variables
          deadnix = {
            enable = true;
            excludes = [".*generated\\.nix$"];
          };
          # Catch Nix syntax errors and anti-patterns
          statix.enable = true;
          # Lint shell scripts for bugs and pitfalls
          shellcheck.enable = true;
          # Format shell scripts
          shfmt.enable = true;
        };
      };
    };

    # Development shells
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
