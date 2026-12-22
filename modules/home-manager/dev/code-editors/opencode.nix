{lib, ...}: let
  # Match llama-swap's --ctx-size. llama-server rejects larger requests instead of
  # truncating them, and opencode then loops re-reading the same file. All three
  # reason before answering, so the output allowance is large.
  limit = context: {
    inherit context;
    output = 16384;
  };
in {
  programs.opencode = {
    enable = true;

    # stylix generates the "stylix" theme but wires it through tui.json, which
    # OpenCode 2 ignores (and warns about). Select the generated theme through
    # cli.json instead, and drop the dead tui block so the warning stops.
    cli.theme = "stylix";
    tui = lib.mkForce {};

    # local llama-swap as an OpenAI-compatible provider, so the models show up in
    # opencode alongside the cloud ones
    settings.provider.llama-cpp = {
      npm = "@ai-sdk/openai-compatible";
      name = "llama.cpp (local)";
      options.baseURL = "http://127.0.0.1:8081/v1";
      models = {
        qwen4-35b-a3b-coder = {
          name = "Qwen4 35B Coder build (abliterated)";
          limit = limit 98304;
        };
        qwen4-35b-a3b = {
          name = "Qwen4 35B (abliterated)";
          limit = limit 131072;
        };
        "minicpm5-15b-a2.5b" = {
          name = "MiniCPM5 15B-A2.5B (abliterated, undocked)";
          limit = limit 131072;
        };
      };
    };
  };
}
