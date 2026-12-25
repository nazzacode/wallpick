{
  description = "Wallpick: wallpaper picker for Wayland. Pictures, videos and shaders on one shelf.";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let each = f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (s: f nixpkgs.legacyPackages.${s});
    in {
      packages = each (pkgs: { default = pkgs.callPackage ./package.nix { }; });
      checks = each (pkgs: {
        engine = pkgs.runCommand "wallpick-engine-test" { nativeBuildInputs = with pkgs; [ ffmpeg-headless shellcheck util-linux procps ]; } ''
          cp -r ${self} src && chmod -R u+w src && patchShebangs src
          shellcheck src/bin/wallpick src/tests/engine_test.sh && bash src/tests/engine_test.sh && touch $out
        '';
      });
    };
}
