# B. Model authoring: what Mendix CLI 0.9.0-beta can create, edit, build and run

Probed 2026-12-24 on Linux x64 in a cloud container, on throwaway apps only.

- `mendix --version`: `Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf)`, "Supported versions to save: 11.12.9, 11.16.1,
  11.17.1, 11.18.0; oldest version that can be read and converted: 9.0.0".
- **0.9.0-beta is the newest published**: `channels/beta.json` names it, there is no `stable.json` (403), and guessed
  versions (0.9.1-beta, 0.10.0-beta, 1.0.0 and others) are 403. So no result needed a second CLI version.
- Mendix 11.18.0 unless a row says otherwise; MxBuild 11.18.0 from `mendix toolchain download 11.18.0` (9.5 s); JDK 25.
- "Raw app" = `mendix app create --target-version 11.18 --app-name App --output-dir <dir>`, with none of the kit's fixes.
- Scripts ran as `mendix script run App.mpr x.scm`, `(save!)` last. Create and edit were separate saved runs.

## Verdicts

| # | Item | Create | Edit | `app check` | MxBuild | Runs | Verdict |
|---|---|---|---|---|---|---|---|
| 1 | JavaScript action | yes | yes | 0 errors | pass | yes, in the browser | **Yes** |
| 2a | Published OData | yes | yes | 0 errors | pass | 200 with data | **Yes** |
| 2b | Consumed OData | yes | auth only | 0 errors | pass | reads rows | **Yes**, contract supplied as text |
| 2c | Published REST | yes | operation flow only | 0 errors | pass | 200, and 401 without sign-in | **Yes** |
| 2d | Consumed REST | yes | yes | 0 errors | pass | 200 | **Yes** |
| 3 | Pluggable widget, `update-widgets!` | yes | yes | 0 errors | pass | renders | **Yes** |
| 4 | Marketplace import and update | yes | yes | 0 errors | pass | not started | **Yes**; the CLI does not download |
| 5a | Web and phone-offline profiles, PWA | yes | yes | 0 errors | pass | page and data after an offline reload | **Yes** |
| 5b | Native profile | only by `transform!` | yes | 0 errors | pass | see 6 | **Partial** |
| 6 | Native pages, nanoflows, JS bundle | yes | yes | 0 errors | pass | Android and iOS JS bundles built; no device | **Partial** |
| 7 | Constants without `bin/mendix-constants.sh` | yes | yes | 0 errors | pass | value read | **Yes** |
| 8 | Workflow, scheduled event, Java action, roles | yes | yes | 0 errors | pass | yes | **Yes** |
| 9 | App versions | create 11.12, 11.16, 11.17, 11.18 | 9.24 to 11.11: after conversion | - | 10.24 converted: pass | - | **Partial** |

## Evidence

### 1. JavaScript action: Yes

- `(create-javascript-action! M '(javascript-action MyFirstModule.JS_Shout (parameters (txt String)) (returns String) (platform web)))`:
  exit 0. The save writes the skeleton `javascriptsource/myfirstmodule/actions/JS_Shout.js`; its body throws "not implemented".
- The CLI writes only the declaration. The code goes between `BEGIN USER CODE` and `END USER CODE` with a file edit.
- `(set-javascript-action! ...)` with a second parameter: exit 0. The save rewrote the signature to `JS_Shout(txt, times)` and
  kept the user code. `CI8458` reminds you to update the source.
- Called from a nanoflow on a button. Playwright read the dialog `JS says ABCABC!`. An Integer arrives as `Big`: use `Number(times)`.

### 2. OData and REST: Yes

- **Published OData**: `create-published-odata-service!` with `(key Code)` gives `CE6624` until the key has a unique rule
  (`add-validation-rule! ... 'unique`). `set-published-odata-service!` added an attribute and set version 1.1.0.
  `GET /odata/items/v1/Items` answered 200 with `"Code":"A1","Label":"First","Pct":40,"Active":false`.
- **Consumed OData**: the CLI fetches nothing. The running app's `$metadata` was passed as text to
  `create-consumed-odata-service!`, then `(add-external-entities! 'Consumer.ItemsClient '(Items))`. The form has no
  authentication clause; `transform!` on `httpConfiguration` set Basic auth. Log: `PROBE odata count=1 first=First`.
  Changing a contract with `set-consumed-odata-service!` was not tested.
- **Published REST**: `create-published-rest-service!` with a primitive path parameter was right first time: no `CE7701`, no
  `CE0847`, no repair. An operation returning a list needs an export mapping (`CE0354`); this one was changed to return a String.
  Answered 200 with Basic auth, 401 without. Restating the service document itself was not tested.
- **Consumed REST**: `create-consumed-rest-service!`, `set-consumed-rest-service!` (timeout 20 to 15) and a `send-rest` step.
  Log: `PROBE selfrest 200 {"found":true,"label":"First"}`.

### 3. Pluggable widgets: Yes

- `(add-pluggable-widget! parent "com.mendix.widget.custom.badge.Badge" 'badge1)` and a Progress bar, values by
  `set-widget-value!`. The browser showed `BadgeTxt` and a bar at `width: 40%`.
- Marketplace Badge 3.2.3 and Badge button 3.3.0 did not differ in definition from the blank app's copies, so
  `update-widgets!` answered `#f` (nothing to do). For a real drift, one property was added to a copy of the Badge button package:
  - `mendix app check`: `error CE0463 ... properties.count: 6 -> 7`.
  - `(update-widgets! 'MyFirstModule)` returned the widget; check 0 errors; MxBuild exit 0.
  - `mendix legacy update-widgets App.mpr`: exit 0, same result.

### 4. Marketplace modules: Yes, once the .mpk is on disk

- **Fetch**: the CLI has no search or download. The API works with a Mendix personal access token:
  `GET https://marketplace-api.mendix.com/v1/content/170/versions` with `Authorization: MxToken <PAT>`, then the item's
  `downloadUrl` (200). Without a token it is 401. CommunityCommons 11.5.1 and 11.5.2 were used (Apache 2.0).
- **Import**: `(import-module! "CC-11.5.1.mpk" '(marketplace (version "11.5.1")))`: exit 0, check 0 errors.
- **Update**: `(import-module! "CC-11.5.2.mpk" 'update "CC-11.5.1.mpk" '(marketplace (version "11.5.2")))` answered
  `(module-updated ... (conflicts 0))`, exit 0. An attribute added to the module beforehand survived.
- `'replace`: exit 0, and that attribute was gone, as documented. No mode on an existing module: `MML5007`, exit 64.
- MxBuild after the import: `BUILD SUCCEEDED`, exit 0 (71 s). The app was not started with the module in it.
- `(sync-java-dependencies!)` failed once with exit 64, `MML5019`: Gradle could not resolve Maven artifacts from this container.
  The cause was not established, and a clean run was not confirmed. The build did not need it.

### 5. Navigation profiles: web Yes, offline Yes, native Partial

- **PWA**: `(set-pwa! 'Responsive '(precaching #t))`: manifest linked, service worker `activated`.
- **Offline**: `(add-navigation-profile! 'Phone_offline 'phone-offline)`, `set-home-page!`, `add-menu-item!`,
  `(set-offline-sync! 'Phone_offline 'MyFirstModule.Item 'All)`. From the built package, on an emulated Pixel 7, with the network
  off and the page reloaded: the page and its data row still showed. The worker first needs time to fill its cache (128 files): a
  reload about 6 s after the first sign-in gave an empty page; after a second online load it worked.
- **Native**: `(add-navigation-profile! 'Native_phone 'native)`: `MML2002 "a kind is 'responsive, 'tablet, 'phone, ..., not native"`,
  exit 64. This works instead:

  ```scheme
  (transform! (car (documents 'NavigationDocument))
    (lambda (r) (with r 'profiles (append (part r 'profiles)
      (list '(Navigation$NativeNavigationProfile (name "Native_phone")
         (nativeHomePage (Navigation$NativeHomePage (homePagePage MyFirstModule.Home_Native)))))))))
  ```

  To edit it, select the profile by reference: `transform! 'Native_phone` is `MML5014`. With the reference, `transform!` set
  `loggingEnabled` and `set-offline-sync!` worked.

### 6. Native mobile: Partial

- **From the blank app**: a page on `Atlas_Core.NativePhone_TopBarOnly`, a nanoflow and the profile above, then edited. Two
  blockers and their fixes:
  - `CE4271 Version '6.0.0' of the module 'NanoflowCommons' is not compatible`: the blank 11.18 app ships a version that a
    native profile refuses. Import Nanoflow Commons 8.0.1 with `'replace`.
  - `CE6108`: a home page on `NativePhone_Default` must be in the bottom bar. Use `NativePhone_TopBarOnly` or add the item.
- **From the starter**: `mendix app create <Blank Native Mobile App 11.18.1 .mpk> --target-version 11.18 ...`: exit 0, check 0
  errors, build exit 0. This is the shorter route: it brings the profile, a page and Native Mobile Resources.
- `mendix legacy collect-native-deps`: exit 0 on both apps.
- **JS bundle: yes, but not with a CLI command.** `app build` writes `deployment/native/` (index.js, metro.config.js, pages) and
  no bundle. MxBuild ships Metro and React Native, so this worked in that folder, exit 0, for `android` and `ios`:

  ```sh
  T=~/.local/share/mendix-cli/toolchain/11.18.0/modeler/tools/node
  $T/linux-x64/node $T/node_modules/@react-native-community/cli/build/bin.js bundle --platform android --dev false \
    --entry-file index.js --bundle-output out.bundle --assets-dest assets --config metro.config.js
  ```

  Both bundles were about 3.3 MB and held the edited caption. It must run in the project's own `deployment/native`: from an
  unpacked package it fails, `Unable to resolve module .../pages/...`, because index.js holds absolute paths.
- **Missing for an installable app**: the Mendix native template, the Android SDK (APK) or Xcode on a Mac (IPA), and signing keys.
  None was attempted, and no device or emulator opened the bundle.

### 7. Constants: Yes, the sync script is not needed on this CLI

Read by an after-startup microflow that logs `@Module.Constant`:

| Case, no `bin/mendix-constants.sh` run | Route | Logged |
|---|---|---|
| Raw app, new constant | `mendix app run` | `const=hello-default` |
| Default edited, second constant added | `mendix app run` | `const=hello-edited second=42` |
| `set-configuration-value!` in Default | `mendix app run` | `const=hello-config` |
| Same raw app | MCP `(start-app!)` | `const=hello-config` |
| `init --blank` app, constant added after init | `mendix app run` | `const=unsynced-default` |
| Synced once with `run-settings.scm`, then edited | MCP `(start-app!)` | `const=EDITED-AFTER-SYNC`: the stale copy does not win |
| Packaged app, `CONSTANTS_MYFIRSTMODULE_GREETING=from-env` | `bin/start` | `const=from-env` |
| Raw **11.12.9** app, JDK 21 | `mendix app run` | `const=hello-default` |

The raw apps also started with security off and no database settings: no exit 111, 104 or 101. Not tested: 11.16 and 11.17 apps,
and a package from `bin/mendix-gate.sh build release`.

### 8. Workflow, scheduled event, Java action, roles: Yes

- **Workflow**: `create-workflow!` (call-microflow and user task), then `insert-activity!`, `rename!`, `set-targeting!`. Both steps
  ran and the user task was created. It is created asynchronously: a count straight after `call-workflow` read 0, 3 s later 1.
  Completing the task was not tested. `[%CurrentUser%]` in targeting never matches (`CW8480`).
- **Scheduled event**: `(create-scheduled-event! M 'SE_Minute 'M.SE_Tick (minutes-schedule 1) 'enabled)`: `PROBE tick` in the log.
- **Java action**: created, parameter added with `set-java-action!`, skeleton rewritten with the user code kept; ran (`java=hello-sfx`).
- **Roles**: `add-module-role!`, `add-user-role!`, `add-module-roles!`, `rename!`. The renamed role was checked as `ItemClerk`.

### 9. App versions

**Create** with `--target-version`: 11.12, 11.16, 11.17 and 11.18 exit 0. 9.0, 9.24, 10.24, 11.0, 11.6 and 11.11 exit 2:
`Mendix 11.11 isn't in this build; it holds 11.12, 11.16, 11.17, 11.18`.

**Open**: real apps, made with Mendix's own `mx create-project` of each version:

| App | `app check` and reads | Write in the same script | `convert --target-version 11.12 -p`, then `11.18` |
|---|---|---|---|
| 9.24.0 | opens; exit 1, `CE2513` and `CE6208` (Java 11) | refused, exit 64 | exit 0, exit 0; the Java errors stay; keeps MPR v1 |
| 10.24.0 | exit 0, 0 errors | refused, exit 64 | exit 0, exit 0; 0 errors; MxBuild 11.18 build exit 0 |
| 11.0.0, 11.6.3, 11.10.0 | exit 0, 0 errors | refused, exit 64 | exit 0, exit 0; 0 errors |
| 11.12.9 | exit 0 | saved, stays 11.12.9 | already 11.12; to 11.18 exit 0 |
| 11.16.1, 11.17.1 | exit 0 | saved, version kept | to 11.12 refused, exit 6; to 11.18 exit 0 |

- **Reading never converts**: the version in the file was unchanged after check, a dry run and a refused write.
- **Does a save convert? Yes, when `(save!)` is sent alone.** An app older than 11.12 opens read-only in the 11.12 engine. A
  write gives `MML5012 "Save once to convert this project to 11.12.9"`. A bare `(save!)` on the 10.24 app then converted it to
  **11.12.9, not 11.18**, exit 0, with a backup in `.mendix-cache/cli/upgrade/`. There is no in-place editing at 9.x, 10.x or
  11.0 to 11.11.
- Not tested: 9.0 to 9.23, 11.11 itself (11.10.0 stands in), an app newer than 11.18, apps with real content.

## Toolkit gotchas

**Stale on 0.9.0-beta with Mendix 11.18**

1. "A blank app cannot run", points 1 to 3 (B-1, B-2, B-3), and the `bin/mendix-constants.sh` step after every constant change or
   import. In: `mendixcli-gotchas.md`, `mendixcli-build-loop.md` (two places), `ROUTING-MENDIXCLI.md`,
   `learned-constants-and-secrets.md`. Check 11.16 and 11.17 before removing the script; it also sets the session timeouts.
2. "A widget-only .mpk cannot be imported (exit 117)": `import-module!` and `mendix legacy module-import` both exit 0.
3. "`create-published-rest-service!` strips `variableType`" (gotchas, and the idioms row): not reproduced with a primitive path
   parameter. Object, list and `HttpRequest` parameters were not re-tested.
4. "Download the .mpk from the Marketplace website by hand": the Marketplace API with a token works from a script.

**New**

1. A widget import keeps the file name, so `Badge-3.2.3.mpk` lands beside `Badge.mpk`: `CE8739 Widget ID ... already occurred`.
   Name the new file like the old one, or delete the old one.
2. A native profile on a blank 11.18 app gives `CE4271` until Nanoflow Commons is replaced with 8.0.1.
3. `add-navigation-profile!` refuses `'native`; use `transform!`, and afterwards address the profile by reference.
4. A bare `(save!)` on an app older than 11.12 converts it to 11.12.9. For 11.18 use `app convert --target-version 11.18 -p`.
5. `app check` on a 9.24 app exits 1 only because of its Java 11 setting; converting does not change that setting.
6. In a microflow, `(set Code ...)` on an entity made in the same script was written as an association (`CE7710`), and the save still
   exited 0. Write `(set Module.Entity.Code ...)`.
7. An offline test needs a second online load before the network goes off.
8. An OData key needs a unique rule (`CE6624`), and a consumed service's authentication needs `transform!`.
