let
  yubikey = "age1yubikey1qgy9lcjxxsyl8z3daz34a4504v9fc2fv20w5784qwhlaz40chms7gjer68d"; # gitleaks:allow

  pc-angelo = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJKo5FTbsC2Ey5qaRfKkTjrn4S5MRTNjxqzy7ZPObS/F";

  users = [yubikey];

  systems = [pc-angelo];

  usersAndSystems = users ++ systems;
in {
  "root_password.age".publicKeys = usersAndSystems;
  "user_password.age".publicKeys = usersAndSystems;
  "wifi-env.age".publicKeys = usersAndSystems;
  "nvchecker-keyfile.age".publicKeys = usersAndSystems;
  "nix-access-tokens.age".publicKeys = usersAndSystems;
  "git_config.age".publicKeys = usersAndSystems;
  "rclone.conf.age".publicKeys = usersAndSystems;
  "restic_password.age".publicKeys = usersAndSystems;
  "nextcloud_caldav.age".publicKeys = usersAndSystems;
  "nixbuild_key.age".publicKeys = usersAndSystems;
  "gemini_api_key.age".publicKeys = usersAndSystems;
  "gemini_base_url.age".publicKeys = usersAndSystems;
  "max98390-galaxybook.bin.age".publicKeys = usersAndSystems;
}
