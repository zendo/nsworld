{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  gettext,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "plasma-gnome-pager";
  version = "1.8.3";

  src = fetchFromGitHub {
    owner = "KenanSalar";
    repo = "plasma-gnome-pager";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ucb86cfYYqYtkGmcEREIBjucKHJkvsG/bHLhFcm45XE=";
  };

  # The plasmoid is pure QML, but Plasma only finds translations through the
  # compiled catalogs under contents/locale, which upstream generates with msgfmt.
  nativeBuildInputs = [ gettext ];

  installPhase = ''
    runHook preInstall

    appletId=com.github.kenansalar.plasma-gnome-pager
    applet=$out/share/plasma/plasmoids/$appletId

    mkdir -p "$applet"
    cp -r package/. "$applet/"

    for po in po/*.po; do
      lang=$(basename "$po" .po)
      localeDir="$applet/contents/locale/$lang/LC_MESSAGES"
      mkdir -p "$localeDir"
      msgfmt --check -o "$localeDir/plasma_applet_$appletId.mo" "$po"
    done

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "GNOME-style virtual desktop pager for the KDE Plasma panel";
    homepage = "https://github.com/KenanSalar/plasma-gnome-pager";
    changelog = "https://github.com/KenanSalar/plasma-gnome-pager/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
  };
})
