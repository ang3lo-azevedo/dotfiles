# shared by the VS Code family of editors
{
  sharedSettings = {
    "files.autoSave" = "afterDelay";
    "files.autoSaveWhenNoErrors" = true;
    "files.autoSaveWorkspaceFilesOnly" = true;

    "workbench.sideBar.location" = "right";
    "workbench.colorTheme" = "Perfect Dark Theme";
    "workbench.iconTheme" = "material-icon-theme";

    "git.confirmSync" = false;
    "git.autofetch" = true;
    "git.enableSmartCommit" = true;

    "vim.startInInsertMode" = false;
    "editor.lineNumbers" = "relative";
    "editor.fontFamily" = "'Lilex Nerd Font Mono', 'JetBrainsMono Nerd Font Mono', monospace";
    "terminal.integrated.fontFamily" = "'IBM Plex Mono', 'Lilex Nerd Font Mono', 'JetBrainsMono Nerd Font Mono', monospace";
    "window.controlsStyle" = "hidden";
    "window.zoomLevel" = 1;

    "explorer.confirmDelete" = false;
    "explorer.confirmDragAndDrop" = false;
    "explorer.confirmPasteNative" = false;

    "chat.editing.confirmEditRequestRemoval" = false;
    "chat.commandCenter.enabled" = false;

    "nix.enableLanguageServer" = true;
    "nix.serverPath" = "nil";
    "nix.serverSettings" = {
      nil.formatting.command = ["nixfmt"];
      nil.nix.flake.autoArchive = true;
    };

    "[nix]" = {
      "editor.defaultFormatter" = "jnoortheen.nix-ide";
      "editor.formatOnSave" = true;
    };

    "github.copilot.enable" = {
      "*" = true;
      "plaintext" = true;
      "markdown" = true;
      "scminput" = true;
    };
    "github.copilot.chat.cli.mcp.enabled" = false;

    # Managed by Nix
    "extensions.autoUpdate" = false;
    "extensions.autoCheckUpdates" = false;
  };
}
