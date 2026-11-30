# Build AppImage unpacks locally instead of uploading them to remote builders
_: prev: {
  appimageTools = prev.appimageTools.override {
    runCommand = name: env: cmd:
      prev.runCommand name (
        env
        // {
          preferLocalBuild = true;
          requiredSystemFeatures = (env.requiredSystemFeatures or []) ++ ["local"];
        }
      )
      cmd;
  };
}
