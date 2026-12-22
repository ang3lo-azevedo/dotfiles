{
  pkgs,
  inputs,
  ...
}: let
  # nixpkgs already ships an unrelated "sonata" (an MPD client), so pull this
  # music player straight from its own flake rather than through pkgs.
  upstream = inputs.sonata.packages.${pkgs.stdenv.hostPlatform.system};
in {
  # Terminal client only: the GPUI desktop build needs nightly Rust (std::mem::DropGuard)
  home.packages = [
    # Upstream's flake misses two inputs: aws-lc, which nixpkgs' cargo hook requires
    # from the system (AWS_LC_SYS_USE_SYSTEM=1), and CA certificates, without which
    # every test that creates an HTTP client fails in the sandbox
    (upstream.sonata.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [pkgs.aws-lc];
      nativeCheckInputs = (old.nativeCheckInputs or []) ++ [pkgs.cacert];
    }))
  ];
}
