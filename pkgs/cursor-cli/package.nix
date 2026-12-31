{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

let
  version = "2026.12.29-c9d2c23";
in
stdenv.mkDerivation {
  pname = "cursor-cli";
  inherit version;

  src = fetchurl {
    url = "https://downloads.cursor.com/lab/${version}/linux/x64/agent-cli-package.tar.gz";
    hash = "sha256-ZKZpORm4UAP4r12pSFzS5qscHe1F+Lpy+inu5lvrz1Y=";
  };

  # The published tarball unpacks into dist-package/. The launcher resolves
  # node and the rest of the runtime relative to the real script path, so
  # bin/cursor-agent must stay a symlink into that tree.
  sourceRoot = "dist-package";

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  # autoPatchelf resolves libstdc++ and libgcc from the C++ runtime.
  buildInputs = [
    stdenv.cc.cc.lib
  ];

  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/cursor-agent $out/bin
    cp -r . $out/share/cursor-agent/
    ln -s $out/share/cursor-agent/cursor-agent $out/bin/cursor-agent
    ln -s cursor-agent $out/bin/agent

    runHook postInstall
  '';

  meta = {
    description = "Grok Build agent CLI";
    homepage = "https://cursor.com/cli";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "cursor-agent";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
