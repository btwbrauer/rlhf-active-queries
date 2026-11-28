{
  description = "rlhf-active-queries, dev shell for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  # A convenience for NixOS, not the source of truth: uv.lock pins the Python
  # dependencies and .python-version the interpreter, the same on every machine
  # in the group. All this does is put uv, just, Manim and LaTeX on PATH and
  # keep uv off the nixpkgs interpreter.
  outputs =
    { nixpkgs, ... }:
    let
      forAllSystems =
        f: nixpkgs.lib.genAttrs [ "x86_64-linux" ] (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.uv
            pkgs.just
            # Renders video/. Not a uv dependency, because it needs Cairo,
            # Pango and LaTeX from the system; the nixpkgs wrapper brings its
            # own LaTeX and ffmpeg. Only the executable: the package itself
            # would put its Python modules on PYTHONPATH, where the venv's
            # interpreter would import numpy built for another Python.
            (pkgs.writeShellScriptBin "manim" ''exec ${pkgs.manim}/bin/manim "$@"'')
            # Builds report/, on the course's TMLR template: pdfLaTeX with the
            # packages tmlr.sty and main.tex load, and latexmk to run BibTeX.
            (pkgs.texliveSmall.withPackages (ps: [
              ps.latexmk
              ps.eso-pic
              ps.booktabs
              ps.natbib
              ps.lm
              ps.amsfonts
              ps.hyperref
              ps.url
              ps.xcolor
            ]))
          ];

          # uv's own CPython build, never nixpkgs': the nixpkgs one does not
          # find the libstdc++ that numpy's wheels and everything above them
          # link against. The uv build loads it through nix-ld, so the host
          # needs programs.nix-ld.enable.
          env.UV_PYTHON_PREFERENCE = "only-managed";

          # torch loads the NVIDIA driver's libcuda from the library path, and
          # NixOS keeps the driver in /run/opengl-driver/lib, which neither
          # that path nor nix-ld's includes. Without it CUDA is unavailable and
          # every run on the GPU fails before its first step.
          shellHook = ''
            export LD_LIBRARY_PATH="/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
          '';

          # Triton, which builds some of the model's kernels at run time, asks
          # /sbin/ldconfig where libcuda is, and NixOS has no ldconfig there.
          env.TRITON_LIBCUDA_PATH = "/run/opengl-driver/lib";
        };
      });
    };
}
