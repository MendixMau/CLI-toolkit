# fixtures/release-strip — captured, not hand-written

Package configuration files captured 2026-12-15 on Mendix CLI 0.0.7-beta (Linux), for `tests/wave2/test-release-strip.sh`.

| Dir | Source |
|---|---|
| pr-1117-raw | purchase-requests (Mendix 11.17, `app/` layout), a scratch copy with one dev override added to its Default configuration (`FeedbackModule.ClientIdentifier` = `dev-override-value`, through `set-configuration-value!`). `mendix create-portable-package` straight into a temp dir; `etc/configurations/Default.conf`, `etc/StudioPro.conf`, `etc/constants/defaults.conf` unzipped as written |
| pr-1117-stripped | the same copy, same model state: `bin/mendix-gate.sh build release --keep` with this branch's gate. Unzipped from the package it kept; its start check printed PASS for production mode, `/debugger/` 404, no demo seed, dev admin password 401 |
| rooster-1112-raw | roostercommissie (Mendix 11.12, JDK 21) release package of 2026-12-11 (`Roostercommissie.zip` in the preview host's package dir): dev overrides `"Integration.ApiKey" = dev-key`, `"Core.DemoAccounts" = "true"`, `DTAPMode = D` |

Only edit: the `adminUser.password` and `debugger.password` values in both `StudioPro.conf` raws are replaced by placeholders
of the same shape (`fixture-dev-admin-pw`, a 3-character `xY1` for roostercommissie, whose real one had 3 characters;
`fixture-debugger-pw-…`). The stripped capture has no password line left, so it needed no edit.
