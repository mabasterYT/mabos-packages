# GTK 3 and 4 with MabOS's live reload of the user's gtk.css: GTK reads ~/.config/gtk-{3,4}.0/gtk.css
# only when an app starts; the patch watches that folder and loads the file again 150 ms after it
# changes (or an empty one once it is gone), so open windows follow a theme switch. The patches are
# MabOS's (from mabasterYT/mabos-gtk3 and mabos-gtk4, its Arch packages); the idea comes from
# saneaspect's gtk4-live-css.
#
# Each is nixpkgs' own GTK with one more patch and the same name, so MabOS can put it in place of
# the system's GTK in programs already built (system.replaceDependencies) without building them
# again. That only holds for the very GTK it was made from, which `original` names: MabOS's system
# takes this flake's nixpkgs, and checks that the two match.
{ gtk3, gtk4 }:
let
  patched = gtk: patch: gtk.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ patch ];
    passthru = (old.passthru or { }) // { original = gtk; };
  });
in
{
  gtk3-mabos = patched gtk3 ./gtk3-user-css-live-reload.patch;
  gtk4-mabos = patched gtk4 ./gtk4-user-css-live-reload.patch;
}
