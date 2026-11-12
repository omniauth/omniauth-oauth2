# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Changes before 1.8.0 were originally published only on [GitHub Releases](https://github.com/omniauth/omniauth-oauth2/releases). The entries below for those versions are taken from there; releases before 1.6.0 have no recorded notes.

## [Unreleased]

### Added

- Log a warning when the `:state` option is a fixed value rather than a
  proc. A fixed state is the same for every sign-in, so the callback
  can't detect CSRF. The fixed state is still used, as before.

### Changed

- **Breaking:** `CallbackError#error_reason` is now only the provider's
  `error_reason` param, such as Facebook's `user_denied`. The
  `error_description` param, which `error_reason` used to hold when the
  provider sent one, is now `CallbackError#error_description`. The second
  argument to `CallbackError.new` is the description, and the reason is
  the `error_reason:` keyword. `CallbackError#message` includes all four.
  ([#69])
- **Breaking:** each sign-in is stored in OmniAuth's
  `session["omniauth.sign_ins"]`, with its origin and params, instead of
  in a second map, `session["omniauth.oauth2"]`, that stored its state
  again. That map, its cap of 5, and the `MAX_STORED_SIGN_INS` constant
  are gone. OmniAuth keeps the latest 3 sign-ins
  (`OmniAuth::Strategy::SignIns::MAX_REMEMBERED_SIGN_INS`). Requires
  OmniAuth 2.4. ([#195])
- Each sign-in stores less, so abandoned ones no longer overflow Rails'
  4 KB cookie session with `ActionDispatch::Cookies::CookieOverflow`. It
  leaves out the redirect URI when it's the callback URL without a query
  string, which the token request then sends. The PKCE verifier is 32
  random bytes in base64url, 43 characters, the shortest RFC 7636 allows,
  instead of 128 hex characters. Three sign-ins with PKCE and an origin
  now add about 1 KB to an encrypted Rails session cookie, where five in
  1.10.0 added about 4.6 KB. ([#195])

### Security

- Require oauth2 2.0.26 or later. The previous floor, 2.0.2, admitted
  every 2.0.x release, including 2.0.2-2.0.21
  ([CVE-2026-54603](https://github.com/advisories/GHSA-pp92-crg2-gfv9),
  a high-severity bearer-token disclosure on cross-origin redirects in
  `OAuth2::Client#request`, the code every token exchange goes through)
  and 2.0.19-2.0.25
  ([GHSA-cmh8-5q25-68v6](https://github.com/ruby-oauth/oauth2/security/advisories/GHSA-cmh8-5q25-68v6),
  cleartext secret logging under `OAUTH_DEBUG`). 2.0.26 is the first
  release outside both affected ranges, so the 2.0.x line stays usable;
  2.1 is also allowed.

  [GHSA-h4fh-g8xf-8255](https://github.com/ruby-oauth/oauth2/security/advisories/GHSA-h4fh-g8xf-8255)
  (critical, cross-origin redirects from the token endpoint) lists
  every release from 2.0.22 up to 2.1.0 as affected, 2.0.26 included,
  and is fully fixed only in 2.1.0. 2.0.26 already strips the
  `Authorization` header, request body, and query parameters from a
  cross-origin redirect, so the client secret, authorization code, and
  PKCE verifier aren't sent on. It still follows the redirect, though,
  and takes the response as the token. 2.1.0 refuses such redirects
  instead. Applications that can resolve oauth2 2.1 should require it
  in their own Gemfile.

### Removed

- **Breaking:** the `omniauth.state`, `omniauth.redirect_uri`, and
  `omniauth.pkce.verifier` session keys. 1.10.0 stores each sign-in by its
  state and only kept writing and reading these keys for code that used
  them directly. A callback whose state has no stored sign-in now fails
  with `csrf_detected`, unless the provider ignores state. To set up state
  in a test, store a sign-in for it, with its `redirect_uri` and
  `pkce_verifier` if the test needs them:

  ```ruby
  session["omniauth.sign_ins"] = {"some-state" => {"redirect_uri" => "https://example.com/auth/example/callback"}}
  ```

  `csrf_detected?` now checks whether a sign-in is stored for the
  callback's state, and the protected `stored_sign_in` returns that
  sign-in, or nil. ([#196])

### Fixed

- Leave `code_verifier` out of the token request when no PKCE verifier is
  stored for the callback, instead of sending it empty.

## [1.10.1] - 2026-11-14

### Fixed

- Keep at most 3 sign-ins in progress instead of 5, and make the PKCE
  verifier 32 random bytes in base64url, 43 characters, the shortest
  RFC 7636 allows, instead of 128 hex characters. With PKCE, about 4
  abandoned sign-ins overflowed Rails' 4 KB cookie session, and the next
  sign-in failed with `ActionDispatch::Cookies::CookieOverflow`. Three
  sign-ins with an origin now take about 2.8 KB of an encrypted Rails
  session cookie, where five took about 5 KB.
  ([#195](https://github.com/omniauth/omniauth-oauth2/issues/195#issuecomment-6850392670))

## [1.10.0] - 2026-10-22

### Added

- RBS type signatures for the strategy, in `sig/`, checked with Steep.
- Support up to 5 sign-ins in progress at once, for example in several
  tabs, instead of failing all but the latest with `csrf_detected`. Each
  one's redirect URI and PKCE verifier are stored by state in
  `session["omniauth.oauth2"]`. The `omniauth.state`,
  `omniauth.redirect_uri`, and `omniauth.pkce.verifier` keys still hold the
  latest sign-in, and the callback falls back to them, so provider gems
  and tests that set them keep working. The strategy also passes the state
  to OmniAuth's `remember_sign_in`, so each callback gets its own sign-in's
  `omniauth.origin` and `omniauth.params`. ([#195])

### Changed

- Require Ruby 2.5 or later.
- Require omniauth 2.3.1 or later, so apps can set
  `OmniAuth.config.allowed_hosts` to reject forged hosts in callback URLs
  (see [GHSA-m27g-v28p-f9fx](https://github.com/omniauth/omniauth/security/advisories/GHSA-m27g-v28p-f9fx)),
  and so each sign-in gets its own `omniauth.origin` and `omniauth.params`.
- Include the refresh token in the credentials whenever the provider
  returns one, not only when the access token expires. Some providers,
  like Twitch, issue expiring tokens without saying when they expire.
  ([#122])
- Fail the request phase with `missing_client_id` when no client ID is
  configured, instead of redirecting to the provider with an authorize
  request it can only reject. ([#65])
- The gem includes only `lib`, `sig`, the license, the README, and the
  security policy, not the specs, changelog, CI workflows, or tool
  configs. ([#179])

### Removed

- The `pkce_verifier` option. Setting it never had any effect, since the
  strategy overwrote it with a fresh verifier on every request, and the
  verifier is no longer kept in `options` at all. ([#184])

### Fixed

- Send the token request the same `redirect_uri` as the authorize request,
  instead of the callback URL with `code` and `state` appended, as
  RFC 6749 requires. ([#93], [#142])
- Send the token request a `redirect_uri` set in `client_options`, which
  oauth2 already sends in the authorize request. ([#161])
- Fail with `invalid_credentials` instead of raising `NoMethodError` when
  oauth2's `raise_errors` is off and the token response has no token.
  ([#138])
- Fail with `csrf_detected` instead of raising `NoMethodError` when the
  session has no stored state or the `state` param isn't a string. ([#189])

## [1.9.0] - 2025-12-11

### Fixed

- Rescue OAuth2 timeouts. ([#169])

### Security

- Prevent timing attacks on the CSRF state check. ([#174])

## [1.8.0] - 2022-06-18

### Changed

- Relax the allowed versions of the oauth2 gem. ([#146])
- Require omniauth `~> 2.0`. ([#152])

## [1.7.3] - 2022-06-19

### Changed

- Relax the oauth2 gem requirement, without the stricter omniauth requirement that 1.8.0 introduces.

## [1.7.2] - 2021-11-02

### Security

- Patch a vulnerability reported to GitLab, where a malicious actor could craft a callback URL that displayed an arbitrary message to users without checking that the callback state matched omniauth's session state. Thanks to the folks at GitLab for upstreaming this fix.

## [1.7.1] - 2021-01-11

### Changed

- Relax the OmniAuth requirement to allow [OmniAuth 2.0.0](https://github.com/omniauth/omniauth/releases/tag/v2.0.0).

## [1.7.0] - 2020-08-11

### Added

- A `pkce` strategy option to use [PKCE](https://tools.ietf.org/html/rfc7636). Enable it with `option :pkce, true`. It uses the recommended `S256` code challenge method by default; to use another, set `option :pkce_options, {code_challenge: proc { |verifier| verifier }, code_challenge_method: "basic"}`. The `code_challenge` must respond to `call`.

## [1.6.0] - 2018-12-14

### Changed

- Require OmniAuth 1.9.0 or later for its additional security updates.
- Update the supported Ruby versions.

### Security

- CVE-2015-1820: Fix the rest-client vulnerability.

## [1.5.0] - 2017-12-13

## [1.4.0] - 2015-10-21

## [1.3.1] - 2015-06-22

## [1.3.0] - 2015-04-22

## [1.2.0] - 2014-07-09

## [1.1.2] - 2014-01-16

## [1.1.1] - 2012-09-18

## [1.1.0] - 2012-07-06

## [1.0.3] - 2012-07-05

## [1.0.2] - 2012-04-27

## [1.0.1] - 2012-04-13

## [1.0.0] - 2011-11-02

## [1.0.0.rc2] - 2011-10-28

## [1.0.0.rc1] - 2011-10-28

## [1.0.0.beta1] - 2011-10-19

## [1.0.0.pr2] - 2011-10-13

## [1.0.0.pr1] - 2011-10-13

[Unreleased]: https://github.com/omniauth/omniauth-oauth2/compare/v1.10.1...HEAD
[1.10.1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.10.0...v1.10.1
[1.10.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.9.0...v1.10.0
[1.9.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.7.2...v1.8.0
[1.7.3]: https://github.com/omniauth/omniauth-oauth2/compare/v1.7.2...v1.7.3
[1.7.2]: https://github.com/omniauth/omniauth-oauth2/compare/v1.7.1...v1.7.2
[1.7.1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.3.1...v1.4.0
[1.3.1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.1.2...v1.2.0
[1.1.2]: https://github.com/omniauth/omniauth-oauth2/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.3...v1.1.0
[1.0.3]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.2...v1.0.3
[1.0.2]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0.rc2...v1.0.0
[1.0.0.rc2]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0.rc1...v1.0.0.rc2
[1.0.0.rc1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0.beta1...v1.0.0.rc1
[1.0.0.beta1]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0.pr2...v1.0.0.beta1
[1.0.0.pr2]: https://github.com/omniauth/omniauth-oauth2/compare/v1.0.0.pr1...v1.0.0.pr2
[1.0.0.pr1]: https://github.com/omniauth/omniauth-oauth2/releases/tag/v1.0.0.pr1

[#65]: https://github.com/omniauth/omniauth-oauth2/issues/65
[#69]: https://github.com/omniauth/omniauth-oauth2/issues/69
[#93]: https://github.com/omniauth/omniauth-oauth2/issues/93
[#122]: https://github.com/omniauth/omniauth-oauth2/issues/122
[#138]: https://github.com/omniauth/omniauth-oauth2/issues/138
[#142]: https://github.com/omniauth/omniauth-oauth2/pull/142
[#146]: https://github.com/omniauth/omniauth-oauth2/pull/146
[#152]: https://github.com/omniauth/omniauth-oauth2/pull/152
[#161]: https://github.com/omniauth/omniauth-oauth2/issues/161
[#169]: https://github.com/omniauth/omniauth-oauth2/pull/169
[#174]: https://github.com/omniauth/omniauth-oauth2/pull/174
[#179]: https://github.com/omniauth/omniauth-oauth2/pull/179
[#184]: https://github.com/omniauth/omniauth-oauth2/pull/184
[#189]: https://github.com/omniauth/omniauth-oauth2/issues/189
[#195]: https://github.com/omniauth/omniauth-oauth2/issues/195
[#196]: https://github.com/omniauth/omniauth-oauth2/issues/196
