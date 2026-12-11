# Unpack locally instead of uploading the archive to remote builders
_: prev: {
  android-studio = prev.android-studio.override {
    stdenv =
      prev.stdenv
      // {
        mkDerivation = args:
          prev.stdenv.mkDerivation (
            args
            // {
              preferLocalBuild = true;
              requiredSystemFeatures = (args.requiredSystemFeatures or []) ++ ["local"];
            }
          );
      };
  };
}
