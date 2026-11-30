{pkgs, ...}: {
  # Real-time scheduling priority for PipeWire
  security.rtkit.enable = true;
  services = {
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };

  # JACK wrapper for PipeWire
  environment.systemPackages = [pkgs.pipewire.jack];
}
