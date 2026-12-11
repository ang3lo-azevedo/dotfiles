{
  pkgs,
  inputs,
  ...
}: let
  sources = pkgs.callPackage "${inputs.ang3lo-nur}/_sources/generated.nix" {};
  reverser_ai = sources.reverser_ai.src;

  # dependencies from ./requirements.txt
  pythonWithReverserAI = pkgs.python3.withPackages (ps:
    with ps; [
      huggingface-hub
      llama-cpp-python
      networkx
      toml
      typer
    ]);
in {
  home = {
    file.".binaryninja/plugins/reverser_ai".source = reverser_ai;

    # sourced by Binary Ninja at launch
    file.".binaryninja/reverser_ai_env.sh".text = ''
      export PYTHONPATH="${pythonWithReverserAI}/${pkgs.python3.sitePackages}:$PYTHONPATH"
    '';

    # own variable instead of PYTHONPATH so other Python tools don't pick these up
    sessionVariables.BINJA_PYTHONPATH = "${pythonWithReverserAI}/${pkgs.python3.sitePackages}";
  };
}
