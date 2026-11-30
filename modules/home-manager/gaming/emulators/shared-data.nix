{
  config,
  lib,
  ...
}: let
  # Symlink configs, saves, and shader caches to eglantine across forks
  canonical = "eglantine";
  forks = [
    "eden"
    "nemyu"
    "lichii"
    "cheezyemu"
    "cheezy"
  ];
  roots = [
    ".config"
    ".local/share"
    ".cache"
  ];

  link = config.lib.file.mkOutOfStoreSymlink;
  home = config.home.homeDirectory;
in {
  home.file = builtins.listToAttrs (
    lib.concatMap (
      root:
        map (fork: {
          name = "${root}/${fork}";
          value.source = link "${home}/${root}/${canonical}";
        })
        forks
    )
    roots
  );
}
