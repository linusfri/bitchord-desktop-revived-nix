{
  lib,
  stdenv,
  fetchFromGitHub,
  gradle_8,
  jdk21,
  cmake,
  git,
  makeWrapper,
  wrapGAppsHook3,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  cairo,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gtk3,
  libGL,
  libpulseaudio,
  libx11,
  libxext,
  libxi,
  libxrandr,
  libxrender,
  libxtst,
  libxxf86vm,
  pango,
}:

let
  gradle = gradle_8.override { java = jdk21; };

  # Skiko, JavaFX, ONNX Runtime and JavaCPP extract native libraries from their jars at runtime and dlopen these.
  runtimeLibraries = [
    alsa-lib
    cairo
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libGL
    libpulseaudio
    libx11
    libxext
    libxi
    libxrandr
    libxrender
    libxtst
    libxxf86vm
    pango
    stdenv.cc.cc.lib
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "bitchord-desktop-revived";
  version = "1.11.0";

  src = fetchFromGitHub {
    owner = "Bntagaaa";
    repo = "BitChord-Desktop-Revived";
    tag = "v${finalAttrs.version}";
    hash = "sha256-boa6mm9hamXWgIDtHRB6o5pYvM3Fpe6bRF0RuBbuAlA=";
  };

  postPatch = ''
    cat ${./nix-distribution.gradle.kts} >> desktopApp/build.gradle.kts

    # AWT names the X11 WM_CLASS after the outermost thread that invokes it.
    # If we do this then the application will be named `com-music-bitchord-desktop-MainKt`.
    # MainKt because thats the class that invokes the program.
    substituteInPlace desktopApp/src/main/kotlin/com/music/bitchord/desktop/Main.kt \
      --replace-fail "fun main() {" "fun main() { java.awt.Toolkit.getDefaultToolkit()"
  '';

  nativeBuildInputs = [
    gradle
    # Builds the Automix analyser JNI library.
    cmake
    # The desktopHaze module applies its patch with `git apply`.
    git
    makeWrapper
    wrapGAppsHook3
    copyDesktopItems
  ];

  buildInputs = [
    glib
    gtk3
  ];

  # cmake is invoked by Gradle instead of the stdenv configure phase.
  dontUseCmakeConfigure = true;
  dontWrapGApps = true;

  mitmCache = gradle.fetchDeps {
    pkg = finalAttrs.finalPackage;
    data = ./deps.json;
  };

  # Skips the Android modules, need an SDK.
  env.BITCHORD_DESKTOP_ONLY = "true";

  gradleFlags = [
    "-Dfile.encoding=utf-8"
    "-Pbitchord.version=${finalAttrs.version}"
    "-Pbitchord.target=linux"
    "-Pkotlin.compiler.execution.strategy=in-process"
  ];

  gradleBuildTask = ":desktopApp:nixDistribution";
  # Record dependencies resolved during the real build too and not only those found by nixDownloadDeps.
  # The update script runs without a C compiler, so the native analyser is skipped there.
  gradleUpdateTask = "${finalAttrs.gradleBuildTask} -x :desktopApp:buildAnalysisNative";

  # The upstream tests need audio hardware and a display.
  doCheck = false;

  installPhase = ''
    runHook preInstall

    distribution=$PWD/desktopApp/build/nix-distribution
    appDir=$out/share/bitchord-desktop-revived
    mkdir -p $appDir
    cp -r $distribution/lib $appDir/lib

    install -Dm644 desktopApp/packaging/icons/AppIcon.png \
      $out/share/icons/hicolor/512x512/apps/bitchord-desktop-revived.png

    runHook postInstall
  '';

  postFixup = ''
    # wrapGAppsHook3 makes makeWrapper a binary wrapper, which lacks --run.
    makeShellWrapper ${lib.getExe' jdk21 "java"} $out/bin/bitchord-desktop-revived \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries} \
      --run 'case "''${XDG_CURRENT_DESKTOP:-}:''${XDG_SESSION_DESKTOP:-}:''${NIRI_SOCKET:+niri}" in *[Nn]iri*) export _JAVA_AWT_WM_NONREPARENTING=1 ;; esac' \
      --set-default MALLOC_ARENA_MAX 2 \
      --add-flags "$(tr '\n' ' ' < $distribution/jvm-args)" \
      --add-flags "-cp '$appDir/lib/*' $(cat $distribution/main-class)"
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "bitchord-desktop-revived";
      desktopName = "BitChord Desktop Revived";
      genericName = "Music Player";
      comment = "Community-maintained BitChord desktop music player";
      exec = "bitchord-desktop-revived";
      icon = "bitchord-desktop-revived";
      categories = [
        "AudioVideo"
        "Audio"
        "Player"
      ];
      startupWMClass = "com-music-bitchord-desktop-MainKt";
    })
  ];

  meta = {
    description = "Community-maintained YouTube Music desktop client";
    homepage = "https://github.com/Bntagaaa/BitChord-Desktop-Revived";
    changelog = "https://github.com/Bntagaaa/BitChord-Desktop-Revived/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = with lib.sourceTypes; [
      fromSource
      binaryBytecode
      binaryNativeCode
    ];
    mainProgram = "bitchord-desktop-revived";
    platforms = [ "x86_64-linux" ];
  };
})
