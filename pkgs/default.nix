{
  pkgs ? import <nixpkgs> {},
  inputs ? {},
  ...
}: let
  # Unshadow packages that have since landed in nixpkgs.
  # zapfast kept off the list: nixpkgs 0.21.3 still can't send group images.
  ang3loReserved = [
    "lib"
    "nixosModules"
    "overlays"
    "ciphey"
    "hayabusa" # nixpkgs calls it hayabusa-sec
    "nordvpn"
    "openlogi"
  ];
  ang3loNurSrc =
    if builtins.pathExists ./ang3lo-nur/default.nix
    then ./ang3lo-nur
    else inputs.ang3lo-nur or null;
  ang3loNur =
    if ang3loNurSrc != null
    then builtins.removeAttrs (import "${ang3loNurSrc}/default.nix" {inherit pkgs;}) ang3loReserved
    else {};
  th3m1ghtyduckNur =
    if inputs ? th3m1ghtyduck-nur
    then inputs.th3m1ghtyduck-nur.packages.${pkgs.stdenv.hostPlatform.system} or {}
    else {};
in
  {} // ang3loNur // th3m1ghtyduckNur
