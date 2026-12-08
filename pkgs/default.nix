{
  pkgs ? import <nixpkgs> {},
  inputs ? {},
  system ? pkgs.stdenv.hostPlatform.system,
  ...
}: let
  # Unshadow packages that have since landed in nixpkgs
  upstreamPkgs = [
    "ciphey"
    "hayabusa" # nixpkgs packages Yamato Security's hayabusa as hayabusa-sec
    "nordvpn"
    "openlogi"
    "zapfast"
  ];
  ang3loNur =
    if inputs ? ang3lo-nur
    then builtins.removeAttrs (inputs.ang3lo-nur.packages.${system} or {}) upstreamPkgs
    else {};
  th3m1ghtyduckNur =
    if inputs ? th3m1ghtyduck-nur
    then inputs.th3m1ghtyduck-nur.packages.${system} or {}
    else {};
in
  {} // ang3loNur // th3m1ghtyduckNur
