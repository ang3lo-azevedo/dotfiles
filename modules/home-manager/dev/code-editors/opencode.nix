{lib, ...}: let
  # Match OLLAMA_CONTEXT_LENGTH. ollama rejects larger requests instead of
  # truncating them, and opencode then loops re-reading the same file.
  limit = {
    context = 32768;
    output = 4096;
  };
in {
  programs.opencode = {
    enable = true;

    # stylix generates the "stylix" theme but wires it through tui.json, which
    # OpenCode 2 ignores (and warns about). Select the generated theme through
    # cli.json instead, and drop the dead tui block so the warning stops.
    cli.theme = "stylix";
    tui = lib.mkForce {};

    # local ollama as an OpenAI-compatible provider, so the models show up in
    # opencode alongside the cloud ones
    settings.provider.ollama = {
      npm = "@ai-sdk/openai-compatible";
      name = "Ollama (local)";
      options.baseURL = "http://localhost:11434/v1";
      models = {
        "huihui_ai/qwen3-coder-abliterated:30b-a3b-instruct-q3_K_M" = {
          name = "Qwen3 Coder 30B (abliterated)";
          inherit limit;
        };
        "huihui_ai/qwen3-coder-abliterated:30b-a3b-instruct-q4_K_M" = {
          name = "Qwen3 Coder 30B q4 (abliterated, slower)";
          inherit limit;
        };
        "huihui_ai/qwen3-abliterated:30b-a3b-instruct-2507-q4_K_M" = {
          name = "Qwen3 30B (abliterated)";
          inherit limit;
        };
        "huihui_ai/qwen3-abliterated:8b" = {
          name = "Qwen3 8B (abliterated, undocked)";
          inherit limit;
        };
      };
    };
  };
}
