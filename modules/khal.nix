{ lib, ... }:

{
  xdg.configFile."khal/config".text = ''
    [calendars]
    [[personal]]
    path = ~/.local/share/khal/calendars/personal/
    type = calendar

    [locale]
    timeformat = %H:%M
    dateformat = %Y-%m-%d
    longdateformat = %Y-%m-%d
    datetimeformat = %Y-%m-%d %H:%M
    longdatetimeformat = %Y-%m-%d %H:%M

    [default]
    default_calendar = personal
    highlight_event_days = true
  '';

  home.activation.khal-calendar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.local/share/khal/calendars/personal"
  '';
}
