{pkgs, ...}: let
  coder = "qwen4-35b-a3b-coder";
  general = "qwen4-35b-a3b";
  # litellm's openai/ prefix talks to any OpenAI-compatible server
  model = "openai/${coder}";
  # aider only knows the context window of models in litellm's own list
  # max_input_tokens is llama-swap's --ctx-size
  metadata = max_input_tokens: {
    inherit max_input_tokens;
    # Qwen4 reasons before answering
    max_output_tokens = 16384;
    input_cost_per_token = 0;
    output_cost_per_token = 0;
    litellm_provider = "openai";
    mode = "chat";
  };
in {
  # keeps aider's scratch files out of every repo without editing each .gitignore
  programs.git.ignores = [".aider*"];

  home = {
    packages = [pkgs.aider-chat];

    file = {
      ".aider.conf.yml".text = ''
        model: ${model}
        # local llama-swap, which ignores the key but litellm requires one
        openai-api-base: http://127.0.0.1:8081/v1
        openai-api-key: local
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

      # the second entry applies with --model openai/qwen4-35b-a3b
      ".aider.model.metadata.json".text = builtins.toJSON {
        ${model} = metadata 98304;
        "openai/${general}" = metadata 131072;
      };
    };
  };
}
