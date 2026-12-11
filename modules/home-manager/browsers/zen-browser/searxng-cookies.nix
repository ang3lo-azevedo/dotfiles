{
  pkgs,
  lib,
  ...
}: let
  cols = "originAttributes, name, value, host, path, expiry, lastAccessed, creationTime, updateTime, isSecure, isHttpOnly, sameSite, schemeMap";
  host = "searxng.pi.at.eu.org";
  now = "cast(strftime('%s', 'now') as integer)";
  ts = "${now} * 1000000";
  # cookie DB schema 17 stores expiry in ms (timestamps stay in µs): seconds read
  # as 1970 and the row is dropped. 400 days is the browser's own cookie cap.
  expiry = "(${now} + 400 * 86400) * 1000";

  # sameSite=256 (unset) and schemeMap=2 (https) match what the site itself sets.
  ins = ctx: n: v: "INSERT OR REPLACE INTO moz_cookies (${cols}) VALUES ('${ctx}', '${n}', '${v}', '${host}', '/', ${expiry}, ${ts}, ${ts}, ${ts}, 0, 0, 256, 2);";

  cookies = {
    autocomplete = "google";
    categories = "general";
    center_alignment = "0";
    disabled_engines = "";
    disabled_plugins = "";
    doi_resolver = "oadoi.org";
    enabled_engines = "";
    enabled_plugins = "oa_doi_rewrite";
    favicon_resolver = "";
    hotkeys = "vim";
    image_proxy = "0";
    language = "auto";
    locale = "en";
    method = "POST";
    query_in_title = "0";
    results_on_new_tab = "0";
    safesearch = "0";
    search_on_category_select = "1";
    simple_style = "black";
    theme = "simple";
    tokens = "";
    url_formatting = "pretty";
  };

  # no container plus container 1, so the prefs apply in every space
  contexts = ["" "^userContextId=1"];

  # Single transaction: a locked database fails once instead of once per row,
  # and never leaves a half-written set of preferences.
  sqlFile = pkgs.writeText "searxng-cookies.sql" (lib.concatStringsSep "\n"
    (["BEGIN IMMEDIATE;"]
      ++ lib.concatLists (map (ctx: lib.mapAttrsToList (ins ctx) cookies) contexts)
      ++ ["COMMIT;"]));

  applyScript = pkgs.writeShellScript "searxng-cookies-apply" ''
    profile="$HOME/.config/zen/ang3lo/cookies.sqlite"
    [ -f "$profile" ] || exit 0
    if ! ${pkgs.sqlite}/bin/sqlite3 -bail "$profile" < ${sqlFile} 2>&1; then
      echo "searxng-cookies: failed to write (browser may be open, will retry next login)" >&2
    fi
  '';
in {
  # fails if the browser is open, the login service below retries
  home.activation.searxngCookies = lib.hm.dag.entryAfter ["writeBoundary"] ''
    $DRY_RUN_CMD ${applyScript}
  '';

  # runs before the browser starts
  systemd.user.services.searxng-cookies = {
    Unit = {
      Description = "Write SearXNG preference cookies to Zen Browser profile";
      After = ["graphical-session-pre.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${applyScript}";
      RemainAfterExit = false;
    };
    Install.WantedBy = ["graphical-session-pre.target"];
  };
}
