# Changelog

All notable changes to roda-gen, Keep a Changelog shape (https://keepachangelog.com/en/1.1.0/), SemVer (https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-06

### Added

- Passkeys in the generated scaffold (webauthn, webauthn_login, webauthn_autofill, webauthn_modify_email): two-phase login with daisyUI views, audit events, GDPR erasure, rack-attack throttles and web specs driven by WebAuthn::FakeClient

### Changed

- Impersonation in the generated scaffold now switches Rodauth's own session through rodauth-become_account instead of a session-key overlay, so Rodauth flows act on the target too; a start requires the target's privileges to be a subset of the impersonator's and refuses closed accounts, accounts with a second factor, self and nesting, and a revoked grant forces the stop on the next request

## [1.0.0] - 2026-12-04

### Added

- Initial release, see the README for what the gem does
