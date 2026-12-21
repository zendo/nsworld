# bionic_translation's source at the revision subprojects/bionic_translation.wrap pins.
#
# meson.build applies patches/bionic_translation on top of it at configure time, so this is the
# unpatched upstream tree: nix/package.nix copies it to subprojects/bionic_translation (writable)
# and lets the configure step patch it, exactly as a wrap checkout would be. Without it meson runs
# `meson subprojects download`, which has no network in the sandbox.
{
  fetchgit,
}:
fetchgit {
  name = "bionic-translation-source";
  url = "https://gitlab.com/android_translation_layer/bionic_translation";
  rev = "6253dec7f24a57a94039a088cb436d880e92e3be";
  hash = "sha256-WbvFNEdD22fo55F5ly+sMDk5kM7sLaItMKFmP3a5CvY=";
}
