{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  fontconfig,
  freetype,
  libx11,
  libxcb,
  libxkbcommon,
  wayland,
  vulkan-loader,
  dbus,
  icu,
  nix-update-script,
}:
let
  # Rune reaches for these with dlopen, so nothing links them and they need a
  # search path at run time.
  dlopenedLibs = [
    fontconfig # system fonts
    freetype # glyph rasterizing
    libx11 # XIM on X11
    libxcb # X11 windows
    libxkbcommon # keymaps, both core and x11
    wayland # Wayland windows
    vulkan-loader # drawing, with a CPU fallback when absent
    dbus # desktop portal, theme, tray
    icu # word and line breaks in Thai, Lao, Khmer, Burmese, CJK
  ];

  # Lets Maia be the Open and Save dialog for other programs (`maia --set-picker`);
  # xdg-desktop-portal older than 1.20.1 only finds it when the portal file is packaged.
  portalFile = builtins.toFile "maia.portal" ''
    [portal]
    DBusName=org.freedesktop.impl.portal.desktop.maia
    Interfaces=org.freedesktop.impl.portal.FileChooser;
  '';
  serviceFile = builtins.toFile "org.freedesktop.impl.portal.desktop.maia.service" ''
    [D-BUS Service]
    Name=org.freedesktop.impl.portal.desktop.maia
    Exec=@out@/bin/maia --portal
  '';
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "maia";
  version = "0.8.4";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "yappologistic";
    repo = "Maia";
    tag = "v${finalAttrs.version}";
    hash = "sha256-kyT9NvTRSxtAL+3OR0WURExn3yTMkbXZgcrYTnvFEt0=";
  };

  cargoHash = "sha256-CT1ritcLVB9OXXi0LjarJwH05i2ApUBGXGZUzgD4v5Y=";

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    install -Dm644 packaging/io.github.yappologistic.Maia.desktop \
      $out/share/applications/io.github.yappologistic.Maia.desktop
    install -Dm644 assets/maia.png \
      $out/share/icons/hicolor/256x256/apps/io.github.yappologistic.Maia.png
    install -Dm644 packaging/io.github.yappologistic.Maia.metainfo.xml \
      $out/share/metainfo/io.github.yappologistic.Maia.metainfo.xml

    install -Dm644 ${portalFile} \
      $out/share/xdg-desktop-portal/portals/maia.portal
    install -Dm644 ${serviceFile} \
      $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.maia.service
    substituteInPlace \
      $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.maia.service \
      --replace-fail @out@ "$out"

    install -Dm644 LICENSE $out/share/licenses/maia/LICENSE
    install -Dm644 assets/THIRD-PARTY-NOTICES.txt \
      $out/share/licenses/maia/THIRD-PARTY-NOTICES.txt
  '';

  # Upstream's tests are GUI tests that open real windows and run desktop programs.
  doCheck = false;

  postFixup = ''
    wrapProgram $out/bin/maia \
      --argv0 maia \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs}
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, keyboard-first file manager";
    longDescription = ''
      A file manager with split panels, tabs, live filtering, previews, git
      history and staging, and background file operations.

      Maia works without these programs and looks for them on PATH at run time:

      - Archives: bsdtar (libarchive) for most formats, 7z (p7zip or 7zip) for
        password-protected archives and 7z, rar and ISO images.
      - PDFs and office documents: pdftoppm, pdfinfo and pdftotext
        (poppler-utils) for PDF previews, metadata and text search; LibreOffice
        for previewing and converting office documents.
      - Pictures: ImageMagick (magick or convert) for editing, converting and
        previewing HEIC, AVIF, TIFF, JPEG XL and camera RAW; exiftool for
        camera metadata.
      - Media: ffmpeg, ffprobe and ffplay for audio/video previews, music tags
        and sound playback.
      - Git and GitHub: git and gh.
      - Network shares and devices: gio (glib) with gvfs for SMB, SFTP and MTP;
        sshfs, rclone, gvfs-mtp, gvfs-gphoto2, gvfs-smb, jmtpfs and gphotofs
        for servers, phones and cameras.
      - Drives and administration: udisksctl (udisks2), pkexec (polkit),
        fusermount3 (fuse3), mkfs.vfat (dosfstools), mkfs.exfat (exfatprogs),
        cryptsetup and b3sum.
      - Printing: lp and lpstat (cups).
      - Other: sqlite3, ollama for semantic search, and xdg-open/xdg-email
        (xdg-utils).

      On NixOS these are not provided by this package; add the tools for the
      features you want to environment.systemPackages.
    '';
    homepage = "https://github.com/yappologistic/Maia";
    downloadPage = "https://github.com/yappologistic/Maia/releases";
    changelog = "https://github.com/yappologistic/Maia/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "maia";
  };
})
