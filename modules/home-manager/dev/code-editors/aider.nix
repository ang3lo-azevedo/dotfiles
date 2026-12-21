{pkgs, ...}: let
  coder = "huihui_ai/qwen3-coder-abliterated:30b-a3b-instruct-q3_K_M";
  coderQ4 = "huihui_ai/qwen3-coder-abliterated:30b-a3b-instruct-q4_K_M";
  # ollama_chat/ routes through ollama's /api/chat, which handles system prompts
  # and tool use better than the legacy ollama/ (/api/generate) path.
  model = "ollama_chat/${coder}";
in {
  # keeps aider's scratch files out of every repo without editing each .gitignore
  programs.git.ignores = [".aider*"];

  home = {
    packages = [pkgs.aider-chat];

    # litellm inside aider reaches the local ollama here.
    sessionVariables.OLLAMA_API_BASE = "http://127.0.0.1:11434";

    file = {
      ".aider.conf.yml".text = ''
        model: ${model}
        # commits are made by hand, with no tool attribution
        auto-commits: false
        attribute-author: false
        attribute-committer: false
        attribute-commit-message-author: false
        attribute-commit-message-committer: false
        attribute-co-authored-by: false
        # .aider* is already ignored globally
        gitignore: false
        dark-mode: true
        analytics-disable: true
        check-update: false
      '';

      # num_ctx sets ollama's context and tells aider the window, so keep it at
      # OLLAMA_CONTEXT_LENGTH. The q4 entry applies with --model ollama_chat/<q4 name>.
      ".aider.model.settings.yml".text = ''
        - name: ${model}
          extra_params:
            num_ctx: 32768
        - name: ollama_chat/${coderQ4}
          extra_params:
            num_ctx: 32768
      '';
    };
  };
}
