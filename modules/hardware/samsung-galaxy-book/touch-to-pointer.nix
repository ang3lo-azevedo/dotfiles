{
  # Lets the user touch-to-pointer service create its synthetic pointer: the
  # bridge itself lives in modules/home-manager/window-manager/touch-to-pointer.nix
  hardware.uinput.enable = true;
  users.users.ang3lo.extraGroups = ["uinput"];
}
