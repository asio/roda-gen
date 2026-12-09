Maintainer smoke test of a generated project, run before a gem release, after a substantive generator change or after a key dependency bump (Roda, Rodauth, Tailwind, daisyUI, Sequel), not packaged in the gem.

The automated part is `bundle exec rake smoke` in the roda-gen checkout: it generates `smoketest_rodagen` under tmp/, runs its real bin/setup against local PostgreSQL, boots it, and asserts the generated tree, deploy files and deploy:check, the rendered README, bin/setup's production guard, seed counts (derived from the seed files, never pinned), RBAC and the audit partition task at the database level, heartbeat and statics, robots.txt, the locale redirects and a Swedish render, the CSP header, web-versus-app role isolation, and a push_sender NOTIFY round trip with a clean INT stop. `SMOKE_FULL=1` also runs the generated app's entire test suite. Fixed names on purpose: the run aborts when leftovers exist, cleans up only when green, and `rake smoke:clean` resets after a red run.

What remains is manual judgment. Generate a project (`bin/roda generate project foo && cd foo && bin/setup`), then:

1. Dev loop

    bin/dev

    web.1 (Puma) and css_app.1 (tailwind --watch) both print started with pid
    an edit to assets/stylesheets/app.css recompiles, for instance a colour in @theme
    edits to views, routes, models and helpers show on the next request without restart
    edits to config/initializers/*.rb need a bin/dev restart, by design
    Ctrl+C stops both processes

2. Browser pass, fresh private window

    / renders with daisyUI styling; navbar app name left, language switcher and Sign in right; footer legal links with the copyright on the same line
    no CSS or CSP errors in the DevTools console on /en, the auth pages and /en/legal/cookies
    the consent banner is an open dialog, the button on /en/legal/cookies opens the preferences popover with JavaScript disabled
    /tru/account/login renders Syriac script (and a native speaker has seen the Turoyo strings at least once)
    create an account, verify by the mail in tmp/mail/, log in, set up OTP from the QR code, log out and back in through /en/account/otp-auth
    <html data-theme="sunset"> set in the Elements panel flips the colours
    Lighthouse on /en: Accessibility 95 or more, the rest 90 or more

3. Console probes, in bundle exec rake irb

    a = Account.first; AccountRole.create(account_id: a.id, role_id: 'admin')
    a.reload.privilege?('accounts.read')
    a.privilege?('made.up')
    AuditLog.record(action: 'never.registered')

    privilege? answers true then false, the grant wrote an rbac.account_role.grant row with actor_type system
    the AuditLog call raises ArgumentError with an AuditAction.create snippet
    an impersonated session (session['previous_account_id'] set by rodauth-become_account) writes metadata.impersonator_id

4. Uploads

    follow the generated README's "Uploads and protected serving" recipe to mount /upload
    dropping a folder in a real browser uploads every nested file with its relative_path (no automated test covers folder drop, the UAT spec only drives the picker)

5. Flags

    with the admin role from step 3, /en/admin/flags lists Flipper features, adding a key creates it, enable and disable apply on reload
    an account without the admin role is refused

6. Deployed host only

    X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy and HSTS come from the Caddy header block, not from Puma
    session cookie Secure in production
    all five units start under the hardened block (systemd cannot be exercised on the macOS dev machine): an upload lands in upload/, a push notification sends, the oneshot timers run green, systemd-analyze security <app> reports the expected score
    a /home/<app>/<app> deploy has ProtectHome=false and both app ReadWritePaths pointed at its tree, or the units fail at start
    caddy's admin socket answers curl --unix-socket /run/caddy/admin.sock http://localhost/metrics as the caddy user, TCP 2019 is closed, and the munin plugin's conf.d entry runs it as caddy
    a POST over 100MB answers 413 from Caddy before reaching Puma
