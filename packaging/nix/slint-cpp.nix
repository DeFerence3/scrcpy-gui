# Slint's C++ library, built from source with the same features as the
# FetchContent build in CMakeLists.txt: winit backend and software renderer only.
{ lib
, stdenv
, fetchFromGitHub
, rustPlatform
, cargo
, rustc
, cmake
, ninja
, pkg-config
, corrosion
, rust-jemalloc-sys
, fontconfig
, freetype
, libxkbcommon
, wayland
, libx11
, libxcursor
, libxi
, libxrandr
, libxcb
}:

let
  # winit and its helpers dlopen these at runtime instead of linking them.
  runtimeLibs = [
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    libxcb
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "slint-cpp";
  version = "1.19.1";

  src = fetchFromGitHub {
    owner = "slint-ui";
    repo = "slint";
    rev = "v${finalAttrs.version}";
    hash = "sha256-HmJDDkG3PN2/vr4ws0751jDyC3gIuzSXE7AD7+l0s9M=";
  };

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) src;
    hash = "sha256-OIrdheq78tFsQkmGKIL19BXzcaXR+c5+Ht+NtaweA0Y=";
  };

  cmakeDir = "../api/cpp";

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    cargo
    rustc
    corrosion
    rustPlatform.cargoSetupHook
  ];

  # slint-compiler links jemalloc; this is the prefixed build tikv-jemalloc-sys expects.
  buildInputs = [ fontconfig freetype rust-jemalloc-sys ] ++ runtimeLibs;

  cmakeFlags = [
    # Slint's exported CMake config prepends the prefix to these, so they
    # must be relative (nixpkgs passes absolute ones by default).
    (lib.cmakeFeature "CMAKE_INSTALL_BINDIR" "bin")
    (lib.cmakeFeature "CMAKE_INSTALL_LIBDIR" "lib")
    (lib.cmakeFeature "CMAKE_INSTALL_INCLUDEDIR" "include")
    (lib.cmakeBool "SLINT_FEATURE_BACKEND_QT" false)
    (lib.cmakeBool "SLINT_FEATURE_RENDERER_SKIA" false)
    (lib.cmakeBool "SLINT_FEATURE_RENDERER_FEMTOVG" false)
    (lib.cmakeBool "SLINT_FEATURE_RENDERER_SOFTWARE" true)
  ];

  # dlopen() searches the RUNPATH of the library that calls it.
  postFixup = ''
    for so in $out/lib/libslint_cpp.so*; do
      [ -L "$so" ] || patchelf --add-rpath "${lib.makeLibraryPath runtimeLibs}" "$so"
    done
  '';

  # The app installs its own copy of libslint_cpp.so and must re-add these.
  passthru = { inherit runtimeLibs; };

  meta = {
    description = "Slint C++ API (winit backend, software renderer)";
    homepage = "https://slint.dev";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
})
