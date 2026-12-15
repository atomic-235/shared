{ lib, ... }:

{
  xdg.configFile."khal/config".source = ../khal/config;

  home.activation.khal-calendar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.local/share/khal/calendars/personal"
  '';
}
