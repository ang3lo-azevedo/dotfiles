{
  # https://kb.mozillazine.org/About:config_entries

  # ===========================================================================
  # Preferences
  # ===========================================================================

  # UI / UX
  "general.autoScroll" = true;
  "browser.ctrlTab.sortByRecentlyUsed" = true;
  # "Touchy" UI density
  "browser.uidensity" = 2;
  # Open popups as tabs instead of new windows; restriction=0 applies to all popup types.
  # (Stripe, Google OAuth on some sites) open as full tabs; sites that check
  # window.opener may break. Set restriction=2 to allow proper popups for OAuth.
  "browser.link.open_newwindow" = 3;
  "browser.link.open_newwindow.restriction" = 2;
  # Block all media autoplay (audio and video). Value 5 = block audio+video.
  "media.autoplay.default" = 5;

  # Spellcheck
  "spellchecker.dictionary" = "pt-PT";
  "layout.spellcheckDefault" = 1;

  # Zen Browsercommand
  "zen.workspaces.continue-where-left-off" = true;
  "zen.tabs.vertical.right-side" = true;
  "zen.view.compact.enable-at-startup" = true;
  "zen.urlbar.behavior" = "float";
  # Force XDG Desktop Portal for file picker and mime handler (fixes 20s delays)
  "widget.use-xdg-desktop-portal.file-picker" = 1;
  "widget.use-xdg-desktop-portal.mime-handler" = 1;
  # Without this, extensions need to be enabled manually after first install
  "extensions.autoDisableScopes" = 0;
  # Extensions are managed declaratively by Nix, so Firefox must not update them
  # itself. A background auto-update of a Nix-pinned add-on re-fires its onInstalled
  # handler, which is what makes Wappalyzer reopen its upgrade page on every launch.
  # Nix delivers new versions on rebuild instead.
  "extensions.update.enabled" = false;
  "extensions.update.autoUpdateDefault" = false;
  "pinned-tab-manager.restore-pinned-tabs-to-pinned-url" = true;
  # Allow userChrome.css to be loaded to speed up UI animations
  "toolkit.legacyUserProfileCustomizations.stylesheets" = true;

  # Downloads
  # Ask where to save each file before downloading
  "browser.download.useDownloadDir" = false;
  # the previously chosen handler; mildly repetitive for common types.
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
  # PipeWire only exposes the camera relay and USB webcams; direct V4L2 also
  # scans the raw IPU7 nodes and misses the FHD webcam.
  "media.webrtc.camera.allow-pipewire" = true;
  # 0 = ask each time (prompt), 1 = allow always, 2 = block always
  "permissions.default.camera" = 0;
  "permissions.default.microphone" = 0;
  "permissions.default.desktop-notification" = 2;
  "permissions.default.geo" = 2;

  # ===========================================================================
  # Privacy & Security
  # ===========================================================================

  # Auto-reject GDPR cookie banners
  "cookiebanners.service.mode" = 1;
  "cookiebanners.service.mode.privateBrowsing" = 1;

  # Prevent websites from moving or resizing the browser window via JS
  "dom.disable_window_move_resize" = true;
  # Sites can trigger the Firefox UI tour; disabling removes that attack surface
  "browser.uitour.enabled" = false;
  # Remote debugging listens on a local port; disable unless actively developing
  "devtools.debugger.remote-enabled" = false;
  # Middle-clicking a tab searches clipboard contents, leaking it to the URL bar
  "browser.tabs.searchclipboardfor.middleclick" = false;
  # CSP violation reports sent to report-uri endpoints can be used to track users
  "security.csp.reporting.enabled" = false;
  # Don't pin downloaded files to the OS recent-documents list
  "browser.download.manager.addToRecentDocs" = false;
  # Battery API leaks charge level and charging state, usable as a fingerprint vector
  "dom.battery.enabled" = false;
  # <a ping> sends a background POST to a tracking URL on every link click
  "browser.send_pings" = false;
  # OCSP sends a certificate status request to the CA for every HTTPS site visited,
  # leaking browsing history to the CA. Firefox uses CRLite for revocation instead,
  # making OCSP redundant.
  "security.OCSP.enabled" = 0;
  # ---------------------------------------------------------------------------
  # No phone-home: studies, experiments, crash reports, captive portal
  # ---------------------------------------------------------------------------

  # Opt out of Firefox shield studies (A/B experiments that change browser behaviour)
  "app.shield.optoutstudies.enabled" = false;
  # Normandy can push and run arbitrary JS experiments without explicit user consent
  "app.normandy.enabled" = false;
  "app.normandy.api_url" = "";
  # Don't send crash report URLs or submit crash data to Mozilla
  "breakpad.reportURL" = "";
  "browser.tabs.crashReporting.sendReport" = false;
  # Keep captive portal checks enabled for redirect detection
  # "captivedetect.canonicalURL" = "";
  # "network.captive-portal-service.enabled" = false;
  # "network.connectivity-service.enabled" = false;

  # ---------------------------------------------------------------------------
  # Safe browsing
  # ---------------------------------------------------------------------------

  # The local malware/phishing check is kept; only the remote hash lookup that
  # sends file metadata to Google on every download is disabled.
  "browser.safebrowsing.downloads.remote.enabled" = false;

  # ---------------------------------------------------------------------------
  # Network: dnscrypt, ECH, prefetch
  # ---------------------------------------------------------------------------

  # Disable IPv6 DNS resolution. If your ISP/router advertises IPv6 but routes it poorly,
  # Firefox will wait up to 5 seconds for IPv6 to time out before falling back to IPv4.
  "network.dns.disableIPv6" = true;
  # Encrypted Client Hello would hide the SNI field from ISPs, but it needs HTTPS (type
  # 65) DNS records, and fetching those through dnscrypt-proxy stalls page loads ~30s on
  # cold domains. Disabled: SNI is visible to the network again, but pages load promptly.
  "network.dns.echconfig.enabled" = false;
  # No HTTPS-RR lookups either: same cold-query stall as ECH above, so keep it off too.
  "network.dns.use_https_rr_as_altsvc" = false;
  # Use the system resolver (dnscrypt-proxy) instead of browser-level DoH.
  # Mode 2 (browser DoH) bypasses dnscrypt-proxy entirely, so its cache never helps
  # and HTTPS record queries go cold to Quad9 on every new domain, causing 20 s+ loads.
  # Mode 0/5 lets dnscrypt-proxy handle all DNS including HTTPS records, with caching.
  # Mode 5 explicitly disables browser DoH (preventing it from bypassing dnscrypt-proxy).
  "network.trr.mode" = 5;

  # Hardware Acceleration settings for smoother scrolling and rendering
  "gfx.webrender.all" = true;
  "media.ffmpeg.vaapi.enabled" = true;
  # Wayland fractional-scale: false renders at integer scale to keep popups fast in Niri
  "widget.wayland.fractional-scale.enabled" = false;

  # Better-Zen: Network Speed Tweaks
  # HTTP/3 stays on despite the tweak lists that turn it off. Cloudflare, Google
  # and Fastly all serve QUIC, and falling back to TCP costs an extra round trip
  # on every new origin, which is the bulk of the wait on a cold page load.
  # Turn this off only on a network that throttles or blocks UDP 443.
  "network.http.http3.enable" = true;
  "network.http.max-connections" = 1800;
  "network.http.max-persistent-connections-per-server" = 10;
  "network.http.pacing.requests.enabled" = false;
  # Fetches full page resources before the user navigates (disable for privacy)
  "network.prefetch-next" = false;
  # DNS-only prefetch (disable for privacy, stops the browser from resolving every link on a page)
  "network.dns.disablePrefetch" = true;
  "network.dns.disablePrefetchFromHTTPS" = true;
  # Pre-resolves DNS based on past behavior (disable for privacy)
  "network.predictor.enabled" = false;
  "network.predictor.enable-prefetch" = false;
  # Opens TCP connections to domains on the current page when hovering
  "network.http.speculative-parallel-limit" = 6;
  "browser.places.speculativeConnect.enabled" = true;
  "browser.urlbar.speculativeConnect.enabled" = true;
  # GIO protocol handlers (gvfs mounts, smb://, sftp://) can be abused to trigger
  # outbound connections; clearing the list removes the attack surface on Linux.
  "network.gio.supported-protocols" = "";

  # ---------------------------------------------------------------------------
  # URL bar: disable Mozilla's expanding suggestion features
  # ---------------------------------------------------------------------------

  # These send URL bar keystrokes to Mozilla/partners for trending searches,
  # weather, Yelp, Wikipedia, MDN, and sponsored results.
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

  # ---------------------------------------------------------------------------
  # Passwords
  # ---------------------------------------------------------------------------

  # Don't autofill saved passwords into forms (requires explicit user action).
  # the popup instead of having it filled automatically.
  "signon.autofillForms" = false;
  # Don't capture credentials from forms that lack a <form> element
  "signon.formlessCapture.enabled" = false;
  # Block subresource requests (images, scripts) from triggering HTTP auth dialogs,
  # which can be used to silently ping an attacker-controlled server with credentials.
  "network.auth.subresource-http-auth-allow" = 1;

  # ---------------------------------------------------------------------------
  # Session / disk
  # ---------------------------------------------------------------------------

  # Don't write form data, scroll position, or POST data to the session store.
  # Level 2 = don't store session data for any page (HTTPS or HTTP).
  "browser.sessionstore.privacy_level" = 2;

  # ---------------------------------------------------------------------------
  # TLS / HTTPS / certificates
  # ---------------------------------------------------------------------------

  # HTTPS-First mode (upgrades HTTP without breaking local/LAN ports)
  "dom.security.https_only_mode" = false;
  "dom.security.https_first" = true;
  # Don't send a background HTTP request when upgrading to HTTPS, it would reveal
  # the site visit to network observers even if the HTTPS connection succeeds.
  # (Re-enabled: disabling this can cause up to 1.5s delay when clicking HTTP links)
  "dom.security.https_only_mode_send_http_background_request" = true;
  # Replay requires an active attacker + non-idempotent endpoint hit within the same session window.
  # "security.tls.enable_0rtt_data" = false;
  # Require RFC 5746 safe TLS renegotiation; drop connections that don't support it.
  "security.ssl.require_safe_negotiation" = true;
  # Show a broken padlock indicator for connections that use unsafe renegotiation
  "security.ssl.treat_unsafe_negotiation_as_broken" = true;
  # Enforce certificate pinning for built-in pins; reject MITM certs even from trusted CAs.
  "security.cert_pinning.enforcement_level" = 2;
  # Use CRLite for certificate revocation: a local bloom filter updated in the background,
  # faster and more reliable than live OCSP lookups (which can time out and fail open).
  "security.remote_settings.crlite_filters.enabled" = true;
  # Mode 2: enforce CRLite, fall back to OCSP only when filter has no data.
  "security.pki.crlite_mode" = 2;

  # ---------------------------------------------------------------------------
  # Tracking protection
  # ---------------------------------------------------------------------------

  # Strict ETP: blocks cross-site tracking cookies and known fingerprinters.
  # Disqus comment sections may not load while logged in; some SSO/OAuth
  # redirects that rely on third-party cookies fail entirely.
  "browser.contentblocking.category" = "strict";

  # ---------------------------------------------------------------------------
  # WebRTC
  # ---------------------------------------------------------------------------

  # Only expose the default route IP to WebRTC, not all local interfaces.
  # Prevents sites from discovering LAN IPs via ICE candidates, but LAN peer-to-peer
  # video calls fall back to relay servers adding latency. LAN IP leakage is a low
  # threat in practice, so the tradeoff is not worth it.
  # "media.peerconnection.ice.default_address_only" = true;

  # ---------------------------------------------------------------------------
  # Fingerprinting
  # ---------------------------------------------------------------------------

  # Fingerprint protection with exclusions for dark mode, timezones, timer precision, and media devices
  "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme,-JSDateTimeUTC,-ReduceTimerPrecision,-JSMathFdlibm,-CanvasRandomization,-MediaDevices";
  # Force dark mode for page content regardless of fingerprinting protection state.
  # 0 = follow browser, 1 = light, 2 = dark, 3 = follow system
  "layout.css.prefers-color-scheme.content-override" = 3;

  # ---------------------------------------------------------------------------
  # Containers
  # ---------------------------------------------------------------------------

  # Enable container tabs (site isolation per identity context)
  "privacy.userContext.enabled" = true;
  # Show the container tab UI in the toolbar and new-tab menu
  "privacy.userContext.ui.enabled" = true;

  # ---------------------------------------------------------------------------
  # Misc
  # ---------------------------------------------------------------------------

  # Show internationalized domain names in punycode in the URL bar.
  # Prevents homograph phishing (e.g. аpple.com with a Cyrillic 'а' looks identical).
  "network.IDN_show_punycode" = true;
  # Block JavaScript execution inside PDFs.
  # auto-totals) won't compute; the fields accept input but formulas don't run.
  "pdfjs.enableScripting" = false;
  # Disable the Beacon API (navigator.sendBeacon): used to fire analytics pings on page
  # unload, bypassing normal request cancellation when the user navigates away.
  # tracking that you may intentionally want will also stop working.
  "beacon.enabled" = false;
  # Cross-origin referrer policy
  "network.http.referer.XOriginPolicy" = 0;
  "network.http.referer.XOriginTrimmingPolicy" = 0;
}
