{ lib
, stdenv
, src
, cmake
, ninja
, pkg-config
, makeBinaryWrapper
, slint-cpp
, systemd
, wayland
, scrcpy
, android-tools
}:

stdenv.mkDerivation {
  pname = "scrcpy-gui";
  version = "0.0.2";
  inherit src;

  nativeBuildInputs = [ cmake ninja pkg-config makeBinaryWrapper ];
  buildInputs = [ slint-cpp systemd wayland ];

  cmakeFlags = [
    (lib.cmakeFeature "SCRCPY_VERSION" "0.0.2")
    # slint-cpp has the software renderer, which the headless UI preview test needs.
    (lib.cmakeBool "SLINT_FEATURE_RENDERER_SOFTWARE" true)
  ];

  doCheck = true;

  # Only the "gui" component: the app, its Slint library, desktop entry and icon.
  installPhase = ''
    runHook preInstall
    cmake --install . --component gui --prefix $out
    runHook postInstall
  '';

  # scrcpy and adb from PATH win; the Nix ones are the fallback.
  # The fixup phase shrinks RUNPATHs to the libraries that are linked, which
  # drops the ones Slint dlopens; add them back to the installed copy.
  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath slint-cpp.runtimeLibs}" $out/lib/libslint_cpp.so
    wrapProgram $out/bin/scrcpy-ui \
      --suffix PATH : ${lib.makeBinPath [ scrcpy android-tools ]}
  '';

  meta = {
    description = "Tray app for mirroring and browsing Android devices with scrcpy";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "scrcpy-ui";
  };
}
