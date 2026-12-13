{
  # https://kb.mozillazine.org/About:config_entries

  # UI / UX
  "general.autoScroll" = true;
  "browser.ctrlTab.sortByRecentlyUsed" = true;
  # touch density
  "browser.uidensity" = 2;
  # popups open as tabs, except script-sized ones (OAuth windows need window.opener)
  "browser.link.open_newwindow" = 3;
  "browser.link.open_newwindow.restriction" = 2;
  # block audio and video autoplay
  "media.autoplay.default" = 5;

  # Spellcheck
  "spellchecker.dictionary" = "pt-PT";
  "layout.spellcheckDefault" = 1;

  # Zen
  "zen.workspaces.continue-where-left-off" = true;
  "zen.tabs.vertical.right-side" = true;
  "zen.view.compact.enable-at-startup" = true;
  "zen.urlbar.behavior" = "float";
  # the GTK file picker takes ~20s to open
  "widget.use-xdg-desktop-portal.file-picker" = 1;
  "widget.use-xdg-desktop-portal.mime-handler" = 1;
  # otherwise Nix-installed extensions start disabled
  "extensions.autoDisableScopes" = 0;
  # Nix updates extensions, and a self-update re-fires onInstalled, which makes
  # Wappalyzer reopen its upgrade page on every launch
  "extensions.update.enabled" = false;
  "extensions.update.autoUpdateDefault" = false;
  "pinned-tab-manager.restore-pinned-tabs-to-pinned-url" = true;
  # needed for userChrome.css
  "toolkit.legacyUserProfileCustomizations.stylesheets" = true;

  # Downloads
  "browser.download.useDownloadDir" = false;
  "browser.download.always_ask_before_handling_new_types" = true;

  # Search
  "browser.search.separatePrivateDefault" = false;
  "browser.search.suggest.enabled" = true;
  "browser.search.suggest.enabled.private" = true;
  # Zen defaults this to false, but URL bar recent searches are read from form history
  "browser.formfill.enable" = true;
  # Zen puts engine suggestions above history, so they crowd out visited sites
  "browser.urlbar.showSearchSuggestionsFirst" = false;
  # Without the ":" prefix the command palette fuzzy-matches ordinary typing and
  # its heuristic result replaces history and search suggestions
  "zen-command-palette.prefix-required" = true;

  # Camera / microphone
  "media.navigator.enabled" = true;
  "media.peerconnection.enabled" = true;
  # PipeWire only exposes the camera relay and USB webcams. Direct V4L2 also
  # scans the raw IPU7 nodes and misses the FHD webcam.
  "media.webrtc.camera.allow-pipewire" = true;
  # 0 = ask, 1 = allow, 2 = block
  "permissions.default.camera" = 0;
  "permissions.default.microphone" = 0;
  "permissions.default.desktop-notification" = 2;
  "permissions.default.geo" = 2;

  # Privacy and security

  # auto-reject cookie banners
  "cookiebanners.service.mode" = 1;
  "cookiebanners.service.mode.privateBrowsing" = 1;

  "dom.disable_window_move_resize" = true;
  "browser.uitour.enabled" = false;
  "devtools.debugger.remote-enabled" = false;
  # middle-clicking a tab searches the clipboard contents
  "browser.tabs.searchclipboardfor.middleclick" = false;
  # CSP reports can be used for tracking
  "security.csp.reporting.enabled" = false;
  "browser.download.manager.addToRecentDocs" = false;
  # fingerprinting vector
  "dom.battery.enabled" = false;
  "browser.send_pings" = false;
  # leaks every visited site to the CA, and CRLite covers revocation
  "security.OCSP.enabled" = 0;

  # Telemetry and experiments
  "app.shield.optoutstudies.enabled" = false;
  # Normandy can push and run arbitrary JS experiments
  "app.normandy.enabled" = false;
  "app.normandy.api_url" = "";
  "breakpad.reportURL" = "";
  "browser.tabs.crashReporting.sendReport" = false;
  # captive portal detection stays on
  # "captivedetect.canonicalURL" = "";
  # "network.captive-portal-service.enabled" = false;
  # "network.connectivity-service.enabled" = false;

  # Safe browsing: keep the local check, drop the remote download lookup to Google
  "browser.safebrowsing.downloads.remote.enabled" = false;

  # Network
  # avoids a 5s wait when IPv6 is advertised but routed badly
  "network.dns.disableIPv6" = true;
  # ECH and HTTPS-RR need HTTPS (type 65) records, and fetching those through
  # dnscrypt-proxy stalls page loads ~30s on cold domains
  "network.dns.echconfig.enabled" = false;
  "network.dns.use_https_rr_as_altsvc" = false;
  # leave DNS to dnscrypt-proxy: browser DoH bypasses its cache and cold
  # HTTPS-record queries cost 20s+ per new domain
  "network.trr.mode" = 5;

  "gfx.webrender.all" = true;
  "media.ffmpeg.vaapi.enabled" = true;
  # integer scale keeps popups fast in niri
  "widget.wayland.fractional-scale.enabled" = false;

  # HTTP/3 stays on: falling back to TCP costs a round trip per new origin.
  # Turn it off only on a network that throttles UDP 443.
  "network.http.http3.enable" = true;
  "network.http.max-connections" = 1800;
  "network.http.max-persistent-connections-per-server" = 10;
  "network.http.pacing.requests.enabled" = false;
  "network.prefetch-next" = false;
  "network.dns.disablePrefetch" = true;
  "network.dns.disablePrefetchFromHTTPS" = true;
  "network.predictor.enabled" = false;
  "network.predictor.enable-prefetch" = false;
  # preconnect on hover
  "network.http.speculative-parallel-limit" = 6;
  "browser.places.speculativeConnect.enabled" = true;
  "browser.urlbar.speculativeConnect.enabled" = true;
  # GIO handlers (smb://, sftp://) can be abused to trigger outbound connections
  "network.gio.supported-protocols" = "";

  # URL bar: these send keystrokes to Mozilla and partners
  "browser.urlbar.quicksuggest.enabled" = false;
  "browser.urlbar.suggest.quicksuggest.nonsponsored" = false;
  "browser.urlbar.suggest.quicksuggest.sponsored" = false;
  "browser.urlbar.trending.featureGate" = false;
  "browser.urlbar.addons.featureGate" = false;
  "browser.urlbar.amp.featureGate" = false;
  "browser.urlbar.importantDates.featureGate" = false;
  "browser.urlbar.market.featureGate" = false;
  "browser.urlbar.mdn.featureGate" = false;
  "browser.urlbar.weather.featureGate" = false;
  "browser.urlbar.wikipedia.featureGate" = false;
  "browser.urlbar.yelp.featureGate" = false;
  "browser.urlbar.yelpRealtime.featureGate" = false;

  # Passwords
  "signon.autofillForms" = false;
  "signon.formlessCapture.enabled" = false;
  # stops images and scripts from raising HTTP auth prompts
  "network.auth.subresource-http-auth-allow" = 1;

  # no form data, scroll position or POST data in the session store
  "browser.sessionstore.privacy_level" = 2;

  # TLS
  # HTTPS-First rather than HTTPS-only, so LAN ports keep working
  "dom.security.https_only_mode" = false;
  "dom.security.https_first" = true;
  # disabling it adds up to 1.5s when clicking HTTP links
  "dom.security.https_only_mode_send_http_background_request" = true;
  # replay needs an active attacker and a non-idempotent endpoint
  # "security.tls.enable_0rtt_data" = false;
  "security.ssl.require_safe_negotiation" = true;
  "security.ssl.treat_unsafe_negotiation_as_broken" = true;
  "security.cert_pinning.enforcement_level" = 2;
  "security.remote_settings.crlite_filters.enabled" = true;
  # CRLite first, OCSP only when the filter has no data
  "security.pki.crlite_mode" = 2;

  # strict ETP can break Disqus logins and SSO that relies on third-party cookies
  "browser.contentblocking.category" = "strict";

  # pushes LAN WebRTC calls through relays, and LAN IP leakage isn't worth that
  # "media.peerconnection.ice.default_address_only" = true;

  # exclusions keep dark mode, local time, timer precision and media devices working
  "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme,-JSDateTimeUTC,-ReduceTimerPrecision,-JSMathFdlibm,-CanvasRandomization,-MediaDevices";
  # wasmdroid runs Android's GPU on WebGL2/WebGPU: reduced limits and randomized
  # readbacks make it reject the GPU as incompatible
  "privacy.fingerprintingProtection.granularOverrides" = builtins.toJSON [
    {
      firstPartyDomain = "wasmdroid.dev";
      overrides = "-WebGLRenderCapability,-WebGLRenderInfo,-WebGLRandomization,-WebGLVendorRandomize,-WebGLRendererConstant,-WebGLVendorConstant,-WebGLVendorSanitize,-WebGPULimits,-WebGPUIsFallbackAdapter,-WebGPUSubgroupSizes";
    }
  ];
  # stale spoof left in prefs.js: it made WebGL report an Intel HD 620
  "webgl.override-unmasked-renderer" = "";
  "webgl.override-unmasked-vendor" = "";
  # 3 = follow system
  "layout.css.prefers-color-scheme.content-override" = 3;

  # Containers
  "privacy.userContext.enabled" = true;
  "privacy.userContext.ui.enabled" = true;

  # Misc
  # web pages get DejaVu fallbacks, the browser UI keeps the GTK font (Inter)
  "font.name.sans-serif.x-western" = "DejaVu Sans";
  "font.name.serif.x-western" = "DejaVu Serif";
  "font.name.monospace.x-western" = "DejaVu Sans Mono";
  "font.name.sans-serif.x-unicode" = "DejaVu Sans";
  "font.name.serif.x-unicode" = "DejaVu Serif";
  "font.name.monospace.x-unicode" = "DejaVu Sans Mono";
  "font.name-list.emoji" = "Apple Color Emoji";
  # system-ui resolves to the GTK font, so sites asking for it (LinkedIn, GitHub)
  # would ignore their own font stacks
  "layout.css.system-ui.enabled" = false;
  # against homograph phishing
  "network.IDN_show_punycode" = true;
  # also stops PDF form formulas from computing
  "pdfjs.enableScripting" = false;
  "beacon.enabled" = false;
  "network.http.referer.XOriginPolicy" = 0;
  "network.http.referer.XOriginTrimmingPolicy" = 0;
}
