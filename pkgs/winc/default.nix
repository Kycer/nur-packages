{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  fontconfig,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  wayland,
}:

let
  assets = {
    x86_64-linux = {
      arch = "x64";
      hash = "sha256-tB8vnRW3zwkChfindV8O4wkXcW4KDrfNOKapNwaKSDQ=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-pHc2+IxczN3l6TTmQ6ZYYp3kpY89IHJiKy8sBNI9f2Q=";
    };
  };
  asset = assets.${stdenv.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "winc";
  version = "0.4.0";

  src = fetchurl {
    url = "https://github.com/DEEIX-AI/Winc/releases/download/v${finalAttrs.version}/Winc-${finalAttrs.version}-linux-${asset.arch}.deb";
    inherit (asset) hash;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
  ];

  buildInputs = [ stdenv.cc.cc.lib ];

  # Winc loads font and window system libraries with dlopen.
  runtimeDependencies = map lib.getLib [
    fontconfig
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    wayland
  ];

  dontUnpack = true;
  installPhase = ''
    runHook preInstall

    dpkg-deb -x "$src" .
    mv usr "$out"
    substituteInPlace "$out"/share/{applications/*.desktop,kio/servicemenus/*.desktop,nemo/actions/*.nemo_action} \
      --replace-fail 'Exec=winc' "Exec=$out/bin/winc"

    runHook postInstall
  '';

  meta = {
    description = "Desktop code editor with Git integration and a built-in terminal";
    homepage = "https://github.com/DEEIX-AI/Winc";
    license = lib.licenses.gpl3Plus;
    mainProgram = "winc";
    platforms = builtins.attrNames assets;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
