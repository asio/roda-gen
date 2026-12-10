# roda-gen

Opinionated scaffolder for Roda, Sequel and PostgreSQL web applications, the gem installs a `roda` executable.

`roda generate project myapp` produces a project that boots at once: Sequel on PostgreSQL 18 with pg_auto_parameterize, Redis sessions, rack-attack, Tailwind v4 with daisyUI, i18n with locale_kit and consent_kit, Rodauth with passkeys, RBAC and an account profile, a partitioned audit log, Shrine uploads with a drop zone, web push, Flipper flags and Split, GDPR export and erasure, LISTEN/NOTIFY daemons, Caddy and systemd deploy files, and an RSpec suite with Playwright browser specs and axe-core checks.

Ruby 3.4 or later.

To see what comes out without installing anything, browse [roda-gen-example](https://github.com/asio/roda-gen-example), a generated project (with a `route` and an `upload` resource) regenerated for each release.

## Install

```sh
gem install roda-gen
```

## Use

```sh
roda generate project my_app
roda g project my_app
```

Any unique prefix of a top-level command resolves, `roda g`, `roda gen` and `roda gener` all reach `roda generate`, the subcommand names (`project`, `daemon`, `model`, `migration`, `route`) have to be spelled out.

`project` takes no options.

After scaffolding:

```sh
cd my_app
bin/setup
bin/dev
```

`bin/setup` bundles, creates the PostgreSQL roles and databases, migrates, seeds, writes the secrets files, builds the CSS and installs the Playwright browser, the generated README covers the rest. It is safe to re-run after a failure and aborts up front when the configured Redis socket or the PG_LOCALE database locale is missing on the host.

## In-project generators

Run inside a project (the cwd has to contain `config/boot.rb`):

```text
roda g daemon heartbeat              lib/daemon/heartbeat.rb, bin/heartbeat and a spec
  --channel=heartbeat                LISTEN/NOTIFY channel, defaults to NAME
roda g model user                    models/user.rb, a spec and a create_users migration
  --plural=people                    for irregulars
roda g migration add_email_to_users  db/migrate/NNN_add_email_to_users.rb with an empty change block
roda g route user                    routes/users.rb, index and show views and a web spec
  --plural=people
roda g upload document               protected-upload flow: uploader + model, migration, route with
  --plural=…                         direct-upload mount and per-account serving, view and web spec
--force                              overwrite existing files, all five
```

The migration number continues past whatever is in `db/migrate/`, so `roda g model user` on a fresh scaffold picks up after the bundled migrations.

## Initializer load order

Files in `config/initializers/` load in numeric order, 00 and 01 register the environments and logger plugins, 02-37 set up state, 40 and up register plugins.

```text
00_environments.rb   01_logger.rb         02_app_config.rb
10_database.rb       15_mail.rb           20_redis.rb
25_rack_attack.rb    30_i18n.rb           35_listen_job.rb
37_shrine.rb
40_routing.rb        41_render.rb         43_static.rb
44_sessions.rb       45_security.rb       46_flash.rb
47_json.rb           48_errors.rb         49_misc.rb
50_mailer.rb         51_locale_kit.rb     52_consent_kit.rb
55_audit_log.rb      56_form_helper.rb    57_rodauth.rb
60_web_push.rb       61_flipper.rb        62_split.rb
```

## Dev

```sh
bundle install
bundle exec rspec
bin/roda generate project tmpapp
cd tmpapp && bin/setup
```

Source edits do not reach the installed gem until it is reinstalled:

```sh
bundle exec rake reinstall
```

The automated smoke test generates a project under a fixed name, runs its real `bin/setup` against local PostgreSQL, boots it and asserts the result; it aborts on leftovers and `rake smoke:clean` resets them:

```sh
bundle exec rake smoke
SMOKE_FULL=1 bundle exec rake smoke   # also runs the generated app's whole suite
```

[CHECKLIST.md](CHECKLIST.md) covers what stays manual.
