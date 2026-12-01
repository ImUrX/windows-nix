{
  lib,
  mkWindowsAppNoCC,
  wineWow64Packages,
  makeDesktopItem,
  makeDesktopIcon,
  copyDesktopItems,
  copyDesktopIcons,
  winSources,
  webview2 ? winSources.webview2,
}:

mkWindowsAppNoCC rec {
  inherit (winSources.synthv-2-pro)
    pname
    version
    src
    ;

  # By default, when a Wine prefix is first created Wine will produce a warning prompt if Mono is not installed.
  # This doesn't happen with the Wine "full" packages, but it does happen with the "base" packages.
  # When this option is set to 'false', DLL overrides are used when the Wine prefix is created, to bypass the prompt.
  enableMonoBootPrompt = false;
  dontUnpack = true;
  wineArch = "win64";
  wine = wineWow64Packages.staging;
  enableVulkan = true;

  # `fileMap` can be used to set up automatic symlinks to files which need to be persisted.
  # The attribute name is the source path and the value is the path within the $WINEPREFIX.
  # But note that you must ommit $WINEPREFIX from the path.
  # To figure out what needs to be persisted, take at look at $(dirname $WINEPREFIX)/upper,
  # while the app is running.
  fileMap = {
    "$HOME/.config/${pname}" = "drive_c/users/$USER/AppData/Roaming/Dreamtonics";
  };

  nativeBuildInputs = [
    copyDesktopItems
    copyDesktopIcons
  ];

  # This code will become part of the launcher script.
  # It will execute if the application needs to be installed,
  # which would happen either if the needed app layer doesn't exist,
  # or for some reason the needed Windows layer is missing, which would
  # invalidate the app layer.
  # WINEPREFIX, WINEARCH, AND WINEDLLOVERRIDES are set
  # and wine, winetricks, and cabextract are in the environment.
  winAppInstall = ''
    # Installer expects a modern Windows version and WebView2 runtime.
    winetricks -q win10
    $WINE ${webview2.src} /silent /install
    $WINE ${src} /VERYSILENT /SUPPRESSMSGBOXES
    wineserver -k

    # Browser login callback behavior works more reliably with a Win7 prefix version.
    winetricks -q win7
  '';

  # This code runs before winAppRun, but only for the first instance.
  # Therefore, if the app is already running, winAppRun will not execute.
  # Use this to do any setup prior to running the app.
  winAppPreRun = "";

  # This code will become part of the launcher script.
  # It will execute after winAppInstall and winAppPreRun (if needed),
  # to run the application.
  # WINEPREFIX, WINEARCH, AND WINEDLLOVERRIDES are set
  # and wine, winetricks, and cabextract are in the environment.
  # Command line arguments are in $ARGS, not $@
  # DO NOT BLOCK. For example, don't run: wineserver -w
  winAppRun = ''
    case "$ARGS" in
      dreamtonics-svstudio2:*)
        $WINE "$WINEPREFIX/drive_c/Program Files/Synthesizer V Studio 2 Pro/synthv-studio.exe" "$ARGS"
        ;;
      *)
        $WINE "$WINEPREFIX/drive_c/Program Files/Synthesizer V Studio 2 Pro/synthv-studio.exe" "$ARGS"
        ;;
    esac
  '';

  # This code will run after winAppRun, but only for the first instance.
  # Therefore, if the app was already running, winAppPostRun will not execute.
  # In other words, winAppPostRun is only executed if winAppPreRun is executed.
  # Use this to do any cleanup after the app has terminated
  winAppPostRun = "";

  installPhase = ''
    runHook preInstall

    OLD_LAUNCHER=$out/bin/.launcher
    NEW_LAUNCHER=$out/bin/${pname}
    # Correct `MY_PATH` in launcher script
    substituteInPlace $OLD_LAUNCHER \
      --replace-fail $OLD_LAUNCHER $NEW_LAUNCHER
    mv $OLD_LAUNCHER $NEW_LAUNCHER

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = pname;
      exec = "${pname} %u";
      icon = pname;
      desktopName = "Synthesizer V Studio 2 Pro";
      genericName = "Singing Voice Synthesis";
      categories = [
        "AudioVideo"
        "Audio"
      ];
      mimeTypes = [
        "x-scheme-handler/dreamtonics-svstudio2"
        "application/x-extension-svp"
      ];
    })
  ];

  desktopIcon = makeDesktopIcon {
    name = pname;
    src = ./icon.png;
  };

  meta = with lib; {
    description = "Singing voice synthesis software and VST3 host for virtual singers.";
    homepage = "https://dreamtonics.com/synthesizer-v-studio/";
    license = licenses.unfree;
    maintainers = with maintainers; [
      imurx
    ];
    platforms = [ "x86_64-linux" ];
  };
}
