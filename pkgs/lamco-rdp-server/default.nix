{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  libGL,
  libva,
  libx11,
  libxkbcommon,
  openh264,
  pam,
  pipewire,
  vulkan-loader,
  wayland,
}:

let
  assets = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha256-X89Y22+wvT1HFu84ufo2k4I1HC81EtTaRvJzruXHDSg=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-0K4FylSv2mhiNuou8TDSP7LmnMYZbM00CQ0JTLdj91w=";
    };
  };
  asset = assets.${stdenv.hostPlatform.system};
  homepage = "https://github.com/lamco-admin/lamco-rdp-server";
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lamco-rdp-server";
  version = "1.4.6";

  src = fetchurl {
    url = "${homepage}/releases/download/v${finalAttrs.version}/lamco-rdp-server_${finalAttrs.version}-1_${asset.arch}.deb";
    inherit (asset) hash;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    libva
    libxkbcommon
    pam
    pipewire
    stdenv.cc.cc.lib
  ];

  dontUnpack = true;
  installPhase = ''
    runHook preInstall

    dpkg-deb -x "$src" .
    mkdir -p "$out/share"
    install -Dm755 usr/bin/lamco-rdp-server "$out/bin/lamco-rdp-server"
    mv usr/share/doc "$out/share/"

    runHook postInstall
  '';

  # The server scans LD_LIBRARY_PATH for OpenH264 and loads GPU drivers at runtime.
  postFixup = ''
    wrapProgram "$out/bin/lamco-rdp-server" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [
        libGL
        libx11
        libxkbcommon
        openh264
        vulkan-loader
        wayland
      ]} \
      --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib
  '';

  meta = {
    inherit homepage;
    description = "RDP server for sharing a Wayland desktop";
    license = lib.licenses.unfreeRedistributable; # BUSL-1.1
    mainProgram = "lamco-rdp-server";
    platforms = builtins.attrNames assets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
