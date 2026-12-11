{pkgs, ...}: {
  # CGJ labs: each lab has its own devShell, these are user-wide so clangd and
  # ad-hoc g++ find the headers outside it
  home.packages = with pkgs; [
    gcc
    cmake
    pkg-config
    glew
    glfw
    glm
    libGL
  ];
}
