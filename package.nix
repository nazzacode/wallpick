{ lib, stdenvNoCC, makeWrapper, python3, quickshell, mpvpaper, neowall, ffmpeg-headless, libnotify, coreutils, findutils, gnugrep, gnused, util-linux }:
stdenvNoCC.mkDerivation {
  pname = "wallpick";
  version = "0.1.0";
  src = lib.cleanSource ./.;
  nativeBuildInputs = [ makeWrapper ];
  buildInputs = [ (python3.withPackages (p: [ p.moderngl p.glcontext ])) ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/wallpick $out/bin
    cp -r bin shell shaders $out/share/wallpick/
    patchShebangs $out/share/wallpick/bin
    makeWrapper $out/share/wallpick/bin/wallpick $out/bin/wallpick \
      --prefix PATH : ${lib.makeBinPath [ quickshell mpvpaper neowall ffmpeg-headless libnotify coreutils findutils gnugrep gnused util-linux ]}
    runHook postInstall
  '';
  meta = {
    description = "Wallpaper picker for Wayland: pictures, videos and shaders on one shelf";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "wallpick";
  };
}
