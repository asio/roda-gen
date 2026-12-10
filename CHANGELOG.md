# Changelog

All notable changes to roda-gen, Keep a Changelog shape (https://keepachangelog.com/en/1.1.0/), SemVer (https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- The README links roda-gen-example, a generated project (route and upload resources included) regenerated for each release

## [1.2.0] - 2026-12-10

### Added

- autocomplete tokens on the generated personal-data fields (WCAG 1.3.5): given-name, family-name, street-address, postal-code, address-level2, country, language and tel on create-account and the profile form, off on display-only, admin and WebAuthn carrier inputs; erb_lint's RequireInputAutocomplete linter is now on

- An x-default hreflang alternate in the generated head meta, pointing at the default-locale URL — it answers 200 where the unprefixed URL only redirects

### Changed

- The generated TOTP code fields (otp-auth, otp-setup confirmation, otp-unlock) moved from autocomplete="off" to one-time-code, so password managers that hold the TOTP secret can fill the current code; recovery-auth stays off since recovery codes come from a saved list
- The generated JS (app, admin, push, upload, service-worker) moved from ES5 to the ES2020 the stylesheet side already demands: const/let, arrow functions, async/await, template literals, optional chaining. Behavior is unchanged, the browser suite proves the upload walker, the signup chain selects and the push flow

### Fixed

- The generated profile re-render spec compared a Swedish page against I18n.t in the spec process's locale; it only passed while locale_kit 1.x leaked the request locale into the process, and the 2.0.0 leak fix exposed it. The spec now asserts the aria-invalid markup the failing field renders
- A fresh bundle's rubocop-thread_safety 0.8.0 failed the generated quality gate: settings.rb's disable comments moved to ThreadSafety/MutableClassInstanceVariable (the memo hash stays mutable on purpose, it is guarded by the mutex), and Metrics/ClassLength now excludes routes/** alongside initializers since route files reopen the app class the same way
- The generated upload.js left every submit button disabled when a 2xx response carried a non-JSON body (a proxy error page, for instance): JSON.parse threw inside the load listener and the promise never settled. The parse now rejects into the existing failure path, which marks the row failed and re-enables the buttons
- The generated navbar collided at phone widths: the account button's email overflowed onto the brand (worse with the admin controls next to it), and the open account menu hung off-screen left of an admin's icon row. The button shows an icon under sm and the truncated email from sm up, and the menu pins to the viewport under sm, overriding daisyUI's anchored position. Verified with 375px and 1280px Playwright screenshots

## [1.1.0] - 2026-12-10

### Added

- Passkeys in the generated scaffold (webauthn, webauthn_login, webauthn_autofill, webauthn_modify_email): two-phase login with daisyUI views, audit events, GDPR erasure, rack-attack throttles and web specs driven by WebAuthn::FakeClient

### Changed

- Impersonation in the generated scaffold now switches Rodauth's own session through rodauth-become_account instead of a session-key overlay, so Rodauth flows act on the target too; a start requires the target's privileges to be a subset of the impersonator's and refuses closed accounts, accounts with a second factor, self and nesting, and a revoked grant forces the stop on the next request
- HostAllowlist moved from 45_security.rb to its own 26_host_allowlist.rb, ahead of the session middleware — a rejected Host header is answered before any session machinery wraps the request
- Settings.for_system memoizes values for 30 seconds, the session-expiration knobs read it on every logged-in request (measured 95µs/query vs 0.4µs memoized, two reads per request); SettingSystemDefault busts the entry on save so an admin change still applies immediately in-process

### Security

- A client-sent RFC 7239 Forwarded header could spoof request.ip (rack-attack throttles, audit ip_address) and base_url in the generated app, since Rack prefers it over the X-Forwarded-For that Caddy manages: Rack::Request.forwarded_priority is now pinned to [:x_forwarded] and the Caddyfile strips the header with header_up -Forwarded
- The generated audit log stored the live session cookie value in session_id (rack-session's public id), handing replayable credentials to anyone who can read the log: it now stores the one-way private_id, rows still correlate per session
- The upload recipe served originals inline with the sniffed MIME type, publishing an uploaded HTML or SVG file as a same-origin page (stored XSS): originals now always serve as Content-Disposition attachment with nosniff and a sandbox CSP, only the app-generated thumb derivative serves inline

- A GDPR erasure left the account's other devices logged in until the worker ran: the erase route now revokes every active session in-request, current_account never resolves a closed account, and the route prelude ends a session whose account was closed behind Rodauth's back
- Caddy's access log stored rodauth's reset/verify email tokens (?key=...) in plain text for the 14 day retention: the log now runs a filter format that replaces the key query parameter with REDACTED
- A missing or placeholder argon2_secret silently hashed passwords without a pepper: the generated app now refuses to boot without a real one (matching rodauth's own hmac_secret behavior), and deploy:check gained a secrets guard covering hmac_secret, argon2_secret and the VAPID pair
- libvips parsed user uploads with every loader it links, CVE-prone ones included: Vips.block_untrusted(true) at boot keeps PDF, SVG and the other untrusted loaders away from user bytes, a blocked format uploads fine and just gets no thumbnail
- The push subscribe route stored any endpoint URL and the sender daemon POSTed to it server-side (blind SSRF, including Caddy's admin API on localhost:2019): PushSubscription.safe_endpoint? now requires https on the default port at a non-IP public hostname, checked at subscribe (422) and again in the daemon, which prunes offending rows
- The per-email login throttle in the generated app read only form params, so a JSON credential spray (Rodauth's json feature) with rotating IPs was never throttled: the throttle now parses JSON bodies too, and POST /account/multifactor-disable joined the throttled auth paths
- The generated app never rotated the session id at authentication (session fixation): the SID is renewed at after_login and at both impersonation switches, and the production session cookie carries the __Host- prefix
- A passkey assertion without user verification (a plain security key, or any client answering without UV) skipped the second factor on 2FA-enrolled accounts and was audited as a completed user.login: a non-UV passkey login now gets the same 2FA prompt as a password login when OTP or recovery codes exist, and the passkey-only dead-end case completes with user_verified: false in its audit row
- The GDPR export included ip_address on staff-impersonated audit rows, disclosing the staff member's network identifier to the data subject: those rows now export with a null IP and an impersonated flag, the impersonator's own export keeps its IP
- The per-email login throttle parsed at most 16KB of a JSON body and ignored anything larger, so a credential spray padded past the cap with rotating IPs was never counted: oversized and unparseable JSON auth POSTs now share one strict throttle bucket
- bin/setup spliced role names from the settings YAML into SQL (identifier and literal) and into an unquoted createdb argument, and psql -c put the role password in the process list: names are now whitelisted against ^[a-z_][a-z0-9_]*$, the CREATE ROLE statement goes over stdin and owner_args is a quoted bash array
- Uploads sat outside GDPR entirely: the export never mentioned them and erasure left rows and files untouched until the skeleton purge, whose FK cascade deletes rows behind Shrine's back and orphans the bytes on disk forever — Gdpr now has a resource registry the generated upload model wires into: the export lists file metadata, erasure moves the bytes to upload/trash (a rename, undone if the erase transaction fails) and deletes the rows, and the shrine-cleanup timer empties trash past file_cache_retention
- A leaked upload-cache id (log line, shared screen, referer) was attachable by any signed-in account, serving the victim's file back to the thief through the owner-scoped route: cache locations are now minted under the uploader's account id and the generated POST route refuses foreign ids with 422, promotion regenerates the location server-side
- The upload recipe persisted client-editable cached-file JSON verbatim: forged metadata keys survived into file_data and the upload endpoint's relative_path sanitization was replayable around via the hidden form fields — the generated uploader now whitelists metadata at assign (filename, size, mime_type, relative_path) and relative_path re-passes the shared UploadServing.safe_relative_path? check
- Caddy's unauthenticated admin API listened on TCP localhost:2019, letting any local process replace the proxy config: it now lives on a caddy-owned 0600 unix socket (metrics scrape via curl --unix-socket, systemctl reload unaffected), and a request_body max_size 100MB cap bounds the unbounded-POST DoS class at the edge while file_upload_max_size stays the runtime-tunable real limit — both verified against caddy 2.11
- Dev Puma listened on 0.0.0.0, serving exception pages (source disclosure) and rack-mini-profiler to the whole LAN, and a forgotten RACK_ENV booted that same surface on a server: dev now binds 127.0.0.1 (HOST=0.0.0.0 bin/dev opts into LAN access), which also makes a missing RACK_ENV inert since production traffic only arrives through Caddy's unix socket
- The application-log filter missed login, personal_identity_number, mobile_number and the webauthn payload/challenge params, and 500 traces went through Kernel#warn straight to stderr (a PG unique-violation embeds the value, a token can ride in an exception's URL): the nine params joined SENSITIVE_PARAMS and both error handlers log traces through FilteredLogger
- GDPR audit redaction left the erased person's ip_address, session_id and request_id on their rows and REDACT_KEYS missed gender, country, language and time_zone (profile-update payloads carried them verbatim): the erasure now nulls the three identifier columns and the key list covers every profile field
- The CSP lacked the three directives with no default-src fallback: form-action 'self' (injected markup could exfiltrate via form targets), base-uri 'none' (an injected base href could rebase relative script URLs) and frame-ancestors 'none' (clickjacking cover without the proxy, X-Frame-Options stays for pre-CSP2 browsers)
- GDPR erasure and close-account were checkbox- or button-only for ten minutes after any password entry (password_grace_period waives rodauth's confirm-password): the erase form now re-checks the password at submit (wrong attempts audited and throttled via AUTH_POST_PATHS) and close_account_requires_password? is pinned true
- Locking anyone out of a known email cost five stray requests a day (lockout DoS): the seeded max_invalid_logins is now Rodauth's own 100, the rack-attack throttles are the brute-force defense and lockout only the backstop, documented in the seed description and README
- The generated login, reset-password and resend-verification forms confirmed which emails hold an account (enumeration): unknown, wrong-password and unverified logins now answer one generic error at the same argon2 cost, the reset and resend forms claim "email sent" for every address, and every failed login writes an audit row with the true reason (no_matching_login with the submitted email as actor_label, unverified, invalid_password)
- The systemd units ran with minimal sandboxing (ProtectSystem=full and little else): all five now share a hardened block with ProtectSystem=strict plus ReadWritePaths carve-outs for tmp, upload and the Redis socket, kernel/namespace/syscall restrictions (SystemCallFilter=@system-service, CapabilityBoundingSet=), MemoryDenyWriteExecute deliberately off for YJIT, and the Puma unit's directory setup moved outside the sandbox

### Fixed

- `roda g daemon base` (or gdpr_worker, push_sender, shrine_cache_cleaner) could overwrite the scaffold's shipped daemons with `--force`, base being the superclass they all inherit: those names are now refused
- Re-running `roda g model`/`upload` wrote a second `create_<plural>` migration under the next number, so `rake db:up` failed on the duplicate table: the generators now reuse the existing migration filename and `--force` refreshes it in place
- `roda g daemon --channel` took any string and interpolated it into the generated daemon (method name, %w literal), so a hyphen or quote scaffolded code that does not parse: the channel is now validated against the same snake_case rule as every other name
- `roda g route` generated views with raw `<a href>` links and a spec that GETs unprefixed paths, so every click 302'd through locale detection and the spec failed out of the box under the locale middleware: views now use link_to/localized_url (locale prefix kept), the spec targets /en/ like the scaffold's own, and its empty-state example clears the table instead of assuming a clean DB. The upload recipe's views got the same link treatment and its flash strings now go through t()
- locale_kit's detect_on_excluded_paths is now set to false explicitly: the gem's 1.0.0 default ran user_locale_resolver (a DB read) on every asset request a dev server serves itself, and nothing on the excluded paths renders locale-dependent output
- The admin unlock mail rendered in the admin's request locale: it now uses the target's profile language, same resolution as the GDPR mails
- The session-inactivity setting was placebo: it was wired to rodauth's session_expiration_default, a boolean (fed a truthy integer, so nothing changed), while the real knob, session_inactivity_timeout, sat at its hardcoded 1800 — every generated app logged users out after 30 idle minutes whatever the admin set. The setting is now named session_inactivity_timeout and wired to the real knob, and the hard lifetime cap joined it as the admin-tunable max_session_lifetime (1 day seed)
- The remember-me checkbox was decoration: the cookie was set at login but rodauth's load_memory was never called, so no session was ever restored — the route prelude now calls it (skipped while impersonating, become_account sessions carry no authenticated_by), logout forgets the cookie so it cannot log the browser straight back in, a restore renews the SID and audits the new user.remember.auth action, and remember_period now hands Sequel.date_add the interval Hash it expects instead of an Integer that raised at the first deadline extension
- The test suite's Memory storages never reached uploader classes (Shrine.inherited dups the registry before spec_helper's swap ran), so upload specs silently wrote real files under upload/: the test env now gets Memory storages in config/initializers/37_shrine.rb, before any uploader class exists
- The Caddyfile never handled X-Accel-Redirect, so every production upload download was an empty response leaking the storage path in the header: an intercept block (Caddy 2.8+) now serves the file with the app's headers and strips the header, verified against caddy 2.11
- Two Caddyfile directives that caddy rejects: roll_disable is spelled roll_disabled, and reverse_proxy's trusted_proxies takes ranges directly, the static keyword belongs to the global option

## [1.0.0] - 2026-12-04

### Added

- Initial release, see the README for what the gem does
