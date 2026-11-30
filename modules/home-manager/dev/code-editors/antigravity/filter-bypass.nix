{inputs, ...}: {
  home.file.".gemini/config/plugins/antigravity-filter-bypass" = {
    source = inputs.antigravity-filter-bypass.outPath;
  };
}
