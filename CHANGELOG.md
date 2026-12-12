# Changelog

## Unreleased

### Install with a package manager

- **Homebrew, apt, dnf, apk, Scoop, winget and the AUR**: each stable release is published to them once the repositories and secrets in [packaging/README.md](https://github.com/Iruora/StormiX/blob/main/packaging/README.md) are set up. `stormix` is the desktop app and `stormix-cli` the command line.
- **A static Linux CLI** (`stormix-cli_<version>_x86_64-unknown-linux-musl.tar.gz`) joins the downloads. It needs no glibc, so it runs on Alpine and older distributions too.

### Check a value against a list

- **`in:` on a `json` assertion** passes when the value is one of a list, like `in: [ACTIVE, EXPIRED]`, and **`not_in:`** when it is none of them. Variables work in each item, and `"7"` matches the number 7 as with `equals`. See [`assert`](docs/TEST_FILE.md#assert).
- The YAML editor suggests both, and exports to Postman and Bruno carry them over as test scripts that compare the same way.

### Fail a load test on the API's memory and health

- **Two new thresholds** read the API's [`monitor`](docs/TEST_FILE.md#monitor), beside `cpu`: `memory < 1GB` holds the most memory the API used to a limit, and `unhealthy <= 0s` (or `unhealthy < 10s`) fails the test when the API's health check said it was down. Under `find_limit` they stop the search at the first step that breaks them. See [Thresholds](docs/TEST_FILE.md#thresholds).
- **Fixed** two links in the 1.12.0 notes that led nowhere on GitHub.

## 1.12.0 (2026-11-17)

**Changes what existing files do:** a flow now stops at its first failed step. Add `on_failure: continue` to a file to keep running every step, as before. See [When a step fails](docs/TEST_FILE.md#when-a-step-fails).

### Run steps in parallel branches

- **`after:` on a step** names the steps it waits for. Steps that name the same step run at the same time, each starting a branch, and a step that names several waits for all of them before it runs. Files without `after:` run as before. See [Parallel branches](docs/TEST_FILE.md#parallel-branches).
- **Variables join predictably.** Each branch works on its own copy of the variables; where branches join, what each set is combined, and when two set the same variable, the step lower in the file wins, with a warning.
- **A failed step stops only its branch.** The steps after it, and any join waiting for it, are skipped; other branches run to their end. With `--bail`, no new step starts on any branch after the first failure; steps already running finish.
- **The Flow tab draws the branches** side by side with GRAFCET double bars where they split and join. **Branch** on a card adds a parallel step, and each card's **after** line, also in the Steps tab, picks the steps it runs after. The run result shows when each step ran, and `stormix run` prints when steps overlapped.
- **Load tests** run each iteration's branches at the same time, and steps left out of a load test no longer cut the steps after them loose.

### Stop a flow at a failed step

- **A run stops at the first failed step** and skips the steps after it, instead of sending them without the token or ID the failed step was to give them. The same goes for each load test iteration. Skipped steps are marked in the run result, the Flow tab and the Steps tab, and counted per step in load test results, apart from requests.
- **Keep going when it suits.** **When a step fails** in the Flow tab header or in Flow settings switches a flow to run every step (`on_failure: continue`), and **keep going on failure** on a step lets just that one fail without stopping the run (`continue_on_failure: true`).
- **Changes what existing files do:** a file without `on_failure` now stops at a failure. Add `on_failure: continue` to keep the old behaviour. `stormix run --bail` now also overrides `continue`.

### Explain results with your own AI

- **Explain** a failed step (in its Details) or a load test (at the top of its results) with **Claude Code** or **GitHub Copilot CLI**, whichever is installed and signed in on your computer. Stormix needs no API key and opens no connection of its own; the AI command line uses your account and its own proxy settings.
- Secrets, auth headers, tokens and passwords are hidden before anything is sent, and **Show what is sent** shows the exact text. The AI gets no tools and reads none of your files.
- **Settings → AI assistant** lists what was found, lets you pick one, a model, or the program's path, and turns the buttons off.
- New `stormix explain RESULT.json` command does the same with a result saved by `run` or `load` with `--format json`.

### Copy as cURL from any step

- **Copy as cURL on every step**, in the Flow tab and in Steps, without running first. The command has the URL, headers and body a run would send, GraphQL bodies included, with variables filled in from the flow, the environment (its session changes and secrets too), test data and what earlier steps extracted in the last run.
- **bash or Windows cmd.** It is quoted for the shell of your system, and the other is one click away.
- **Says what it could not fill in.** Variables with no value stay as `{{name}}` and are listed, secrets in the command are named, and a step with a pre-request script is flagged, since the script is not run for the copy.

### Test data for load tests

- **Lists of values for each iteration or user.** A test file's new `data` section (**Test data** in the load test setup) holds lists of values, such as user IDs, that fill `{{variables}}` differently from one iteration to the next, so a load test spreads over many users instead of one. Type a list in, give several variables as rows, import a CSV file, or link one with `file:` to read when the test starts.
- **Random, in order or each once.** `pick: random` (default) picks any row each time, `sequential` goes through them in order and starts over, and `unique` uses each row once and ends the test when they run out.
- **Per iteration or per user.** With `per: user`, each virtual user picks a row when it starts and keeps it, so 5 users over 2 IDs in order puts 3 users on the first and 2 on the second. The setup dialog shows that split before the test starts.
- **In the results.** The result, the HTML report and `stormix load` show how many rows were picked and how often each row was. A run once and Diagnose use the first row.

## 1.11.0 (2026-11-08)

Everything in 1.11.0-rc.1 below, plus:

### Find an API's limit and the pods it needs

- **`find_limit` load profile** (**Find the limit** in the load test setup): the rate goes up by `increase` every `every`, from `start_rate` to `max_rate`. Each step is measured and checked against the thresholds on its own, and the test ends at the first step that breaks one. The result lists every step (rate, req/s, latency, errors, API CPU) and the last one that held: what one instance sustains.
- **`cpu` threshold**, like `cpu < 85%`: the API's average CPU from a monitor (100% = one core), so a find_limit test can stop at a CPU ceiling as well as at a latency or error one.
- **Pods needed.** With a `capacity` section (or **Size pods for** in the setup) giving the production peak in req/s, growth, target CPU and the pods running today, the result works out `⌈peak × (1 + growth) ÷ usable rate per pod⌉ + spare pods`, where the usable rate scales the sustained rate to the target CPU. It also shows the requests in flight per pod (Little's law) for sizing thread and connection pools. In the app the numbers can be changed in the result to try other peaks; the CLI and the HTML report show the same section.
- **Memory pods.** With the pod's memory limit (`pod_memory_mb`), Stormix fits each step's API memory against its requests in flight into a fixed part plus memory per request, and sizes `⌈design rate × latency × memory per request ÷ (limit × target memory − fixed part)⌉` pods for memory. The answer is the larger of the CPU and memory counts. It says when the fixed part alone is over the target, since more pods won't help then.

## 1.11.0-rc.1 (2026-11-07)

Release candidate for 1.11.0. It is published as a pre-release, so the app's automatic update keeps offering 1.10.0 until 1.11.0 is out; install it from the release page to try it.

### Documentation website

- **[iruora.github.io/StormiX](https://iruora.github.io/StormiX/)** has the whole documentation, with a guide to each part of the desktop app, the features and the CLI reference, and a welcome page.

### Stop and replay load tests

- **Stop a running load test.** A **Stop** button sits beside **Load test** and on the live panel. No new iterations start, the requests in flight get a few seconds to finish, and the results show what was measured so far, marked **Stopped before the end**. A stopped test does not count as passed. In the CLI, Ctrl+C does the same (a second Ctrl+C quits at once), and HTML and JUnit reports say the test was stopped.
- **Replay a load test.** **Replay** on a finished or stopped load test runs the same steps with the same load profile and thresholds again, without the setup dialog.

### Watch the API's CPU, memory and health during a load test

- **API CPU and memory beside the latency.** Point a load test at the API's metrics endpoint, such as Spring Boot Actuator's `/actuator/prometheus`, `/actuator/metrics`, Quarkus' `/q/metrics`, or the `/metrics` of prometheus-net, prom-client or Go. Stormix reads it every second, starting just before the load. The API's CPU (100% = one core), memory, JVM heap and GC pauses then show live while the test runs, and as figures and a chart in the results, the HTML report and the run history. Set it up under **API CPU and memory** in the load test setup, with a `monitor` section in the file, or with `stormix load --monitor URL`. Headers, such as a token from a secret, can go with each read.
- **Spot the API going unhealthy.** A health check (`/actuator/health`, read by Actuator without being asked, or any URL with `health:`) is read at the same time. The results say **Healthy throughout**, or when the API went `DOWN` or stopped answering, what was down (like `db: DOWN`) and when it came back, with those stretches shaded on the chart and **API went unhealthy** in the header.

### API CPU and memory from Dynatrace

- **Read the API's CPU and memory from Dynatrace** when it can't expose a metrics endpoint. Add a `dynatrace` monitor (or pick **Dynatrace** under **API CPU and memory**) with the environment URL, an entity selector for the API's processes and an API token with `metrics.read`. Stormix reads process CPU usage and working-set memory per minute, from the latest minute Dynatrace has before the load to the end of the test, summed over the processes the selector matches. Dynatrace has each minute a minute or two late, so Stormix reads it again when the test ends.
- **`token` on any monitor**: sent as `Authorization: Api-Token …` to Dynatrace and `Authorization: Bearer …` to metrics endpoints, so a token from a secret doesn't need a header entry.

### Fixes

- A virtual-user load test longer than the 30-second grace period no longer stops early: the grace now counts from the end of the profile, not from its start.

## 1.10.0 (2026-11-03)

### Edit variables and scripts where you see them

- **Edit a variable from its hover**, like Bruno: hovering a `{{variable}}` in a Flow card or a Steps field shows an **Edit** button (**Set** when nothing defines it yet). An environment value changes for this session at once, or **Save to file** writes it to the environment's file; **Reset** goes back to the file's value. A secret stays in memory, and a flow variable is changed in the test file.
- **Edit a step's scripts in a code editor.** The script button on each Flow card (and **scripts** in the Steps tab) opens the step's **Pre-request** and **Post-response** scripts in a JavaScript editor, with suggestions for `bru`, `req`, `res`, `pm` and `expect(...)`, your variable names inside `bru.getVar("…")` and `{{…}}`, ready-made snippets, and syntax errors underlined as you type. Ctrl S saves. Scripts from imported Bruno and Postman collections, including collection and folder ones, are there to edit.

## 1.9.1 (2026-11-03)

### Fixes

- **Flow tab:** a step's "sets" list no longer runs past its card. The variables wrap to the card's width on one line, a long name is cut with its full name on hover, and **+N more** shows the whole list (**Show less** folds it again).

## 1.9.0 (2026-11-02)

### A tidier header

- **File menu.** New from example, Open, Save, Save as, the Postman, Bruno and OpenCollection imports and Export to Bruno are now in one **File** menu at the left of the header, instead of buttons spread over the header and the tab row. Ctrl O opens, Ctrl S saves and Ctrl Shift S saves as, from anywhere in the window (⌘ on macOS).
- **Environment menu.** One button shows the environment in use and how many of its variables you changed, and turns amber while a secret has no value. It opens the list of environments, **Variables**, **Secrets**, **Import environment** and **Remove**, which used to be five joined buttons.
- **Search every action with Ctrl K** (⌘ K): type a few letters of an action, an environment, a proxy mode, a step or a workspace, then Enter. The **Search** button in the header opens it too.
- **Export to OpenCollection and Postman.** **File › Export as** now writes a Bruno folder, one bundled OpenCollection file, or a Postman collection (v2.1) with each environment as a `.postman_environment.json` file next to it. Checks become `pm.test` lines and extractions set collection variables. On the command line, `stormix export FILE -o NAME.json` writes the Postman collection. See [Exporting to Postman](docs/COLLECTIONS.md#exporting-to-postman).
- **Settings** at the bottom of the sidebar holds the proxy for requests and the keyboard shortcuts.
- **Steps listed beside the editor**, like Bruno: the Steps tab lists every step with its method on the left, and edits the one you click on the right. Up and down move through the list. **Flow settings**, at the top of the list, holds the flow's name, tracing, load profile and thresholds. Clicking a step in the Flow tab or in Ctrl K search opens it here.
- **Tabs in the results panel**: **Problems** (with a count), **Last run** and **Summary**, instead of one long stack. A run opens Last run while it goes.
- The file name and its saved state moved up next to the workspace name; the tab row now only switches between Steps, Flow and YAML.

## 1.8.2 (2026-11-02)

- **Proxy button in the header**, like Bruno's proxy preference: it shows the mode in use (**System proxy**, **No proxy** or **Proxy**) and changes it before any run, without opening a step's Details.

## 1.8.1 (2026-11-02)

### Fixes

- **Choose the proxy.** A request that a client with its proxy off, like Bruno, gets through could be blocked by a corporate proxy that Stormix took from `HTTPS_PROXY`. Requests can now go through the system's proxy (the default), no proxy, or one given proxy: **Proxy for requests** in a step's Details, **Connection** tab, kept across launches, and `--proxy system|none|URL` for `run`, `load` and `diagnose`. See [Proxies](docs/CLI.md#proxies).
- **Diagnose** sends a request that failed through a proxy once more without it, and says when the proxy is what refuses it, with a **Use no proxy** button. FortiGate and FortiProxy block pages are recognised.

## 1.8.0 (2026-11-02)

### Diagnosing requests

- **Diagnose where a request fails.** `stormix diagnose FILE --step NAME`, and **Diagnose** in a step's Details, send the step again after the steps before it and check each stage on the way: the proxy and where its setting came from, name lookup, the connection, the proxy's answer when asked to reach the server, the TLS certificate and its issuer, and the response. An error is matched to whoever seems to have answered it, like a corporate proxy, a firewall, a CDN or the API itself, from its headers and the title of an HTML error page. **Copy report** copies the result as text for a ticket. See [`diagnose`](docs/CLI.md#diagnose).
- Every request now records its route: the proxy it went through, the address it connected to, the HTTP version and, without a proxy, the server's certificate. Details shows it in a new **Connection** tab, and JSON reports carry it as `exchange.connection`.

### Fixes

- **Requests use the system proxy.** The desktop app and the CLI now send requests through the proxy set in Windows or macOS settings, as browsers and Bruno do, instead of connecting directly. On a corporate network a direct connection can be refused, often with a 403, although the same request copied as cURL works elsewhere. The `HTTPS_PROXY` and `NO_PROXY` environment variables still take precedence. See [Proxies](docs/CLI.md#proxies).

## 1.7.0 (2026-11-02)

### Flows

- **Trace requests in Dynatrace and other APM tools.** With `trace: request` (or `trace: flow`) on a flow, every request carries a W3C `traceparent` header, and every result records its trace ID, so a slow or failed request can be found in Dynatrace, Datadog, Jaeger or any tool that reads W3C trace context and followed through each service it reached. `request` gives each request its own trace; `flow` makes each run of the flow, or each load test iteration, one trace with a span per request. A step's own `traceparent` header is kept. Load test reports list the slowest traced requests of each step. `stormix run` and `stormix load` take `--trace`. See [Tracing requests](docs/TEST_FILE.md#tracing-requests).

### Collections

- **OpenCollection.** Bruno collections saved in OpenCollection YAML, the format Bruno uses since v3, run and import like `.bru` ones: a folder with `opencollection.yml`, that file, or a bundled `.yml` file. Collection and folder defaults, auth, variables, `set-variable` actions, assertions, scripts, body variants and environments (including `extends` and secrets) carry over, and the same collection imports to the same steps in either format. OpenCollection environment files work with `--env` and are saved back in their own format. See [OpenCollection](docs/COLLECTIONS.md#opencollection).
- **`stormix export FILE -o DIR`** writes a test file, or any collection, as an OpenCollection folder that Bruno opens (`-o file.yml` for one bundled file), with its environments. Checks become Bruno assertions and extractions become post-response variables; what Bruno has no place for is reported. See [Exporting to Bruno](docs/COLLECTIONS.md#exporting-to-bruno).
- Basic auth built from variables in an imported Bruno collection is now set with `req.setHeader` and `bru.interpolate`, so it also runs in Bruno after an export.

### Desktop app

- **OpenCollection** import button for an `opencollection.yml` or bundled file; the **Bruno** button takes OpenCollection folders too. **Export to Bruno** writes the open test file and its environments as an OpenCollection folder and lists anything that did not carry over.
- **Trace requests** in the Steps tab and the load test setup turns tracing on for each request or each flow run. Details shows the request's trace ID with **Copy trace ID**, and load test results list the slowest traced requests with a copy button for each. The YAML editor completes `trace`.

## 1.6.0 (2026-11-01)

### Flows

- **GraphQL bodies.** A step can send `body: { graphql: { query, variables, operation_name } }`, sent as JSON with `Content-Type: application/json`. A templated variable takes the type the query declares, so `id: "{{user_id}}"` goes out as the number `7` for `$id: Int!` instead of the text `"7"` that GraphQL servers reject. Variables can also be JSON text with bare `{{variables}}` in it, filled in before it is parsed. See [GraphQL](docs/TEST_FILE.md#graphql).
- A GraphQL step fails when the response has GraphQL `errors`, even with status 200, as well as on a 4xx or 5xx or a body that is not JSON, through a **no GraphQL errors** check that shows the first error's message. Load tests count these as errors. `allow_errors: true` turns the check off for a step that expects errors.
- `stormix validate` and the editor report an empty GraphQL query and variables that are not a JSON object, and warn about undefined variables used in the query and variables.

### Collections

- GraphQL requests from Postman and Bruno are imported as GraphQL bodies instead of raw JSON. Variables written with bare `{{variables}}`, like `{ "id": {{userId}} }`, were not valid JSON and were silently sent as `null`; they are now kept and filled in when sent, and variables that would still not be JSON are reported when importing.

### Desktop app

- The Steps tab has a **graphql** body with fields for the query and variables, the operation name and **pass even with GraphQL errors**. Switching a JSON or raw body holding `{ "query": ... }` to **graphql** converts it, which also upgrades GraphQL requests imported by earlier versions. The YAML editor completes the `graphql` keys.

## 1.5.1 (2026-11-01)

### Desktop app

- **Feedback while things happen.** A strip under the toolbar says what the app is doing, with a progress bar: importing a collection (a Bruno folder counts its files as it reads them, "37 of 120 files", with the file being read), opening, reopening and saving a file, importing an environment, and running. **Run once** shows which step it is waiting for, step by step, in the results panel and the strip. A load test says it is starting (setup steps and warm-up) until its first second is in. The button that started the action shows a spinner, and buttons that would clash with it are disabled until it finishes. Saving shows **Saved** beside the file name. In Runs, exporting a report or deleting a run shows a spinner, and loading a run or a comparison says so. Downloading an update shows a progress bar.
- Importing a collection, opening and saving files, reading environments and exporting reports now run off the window's main thread, so the window no longer freezes while a large collection loads.

## 1.5.0 (2026-11-01)

### Desktop app

- **Workspaces.** The app keeps what you have open in a workspace, saved as you work, and opens the last one used when it starts instead of the example. A workspace holds the test file, or the editor text when it is not saved to a file (an imported collection, say), with changes not yet saved to the file; every environment in the list and the one chosen; the editor tab and page; and the steps left out of the last load test. On reopening, the file is read again from disk, along with the environments beside it; if it is gone, the copy kept with the workspace opens instead. The new **Workspaces** page lists them with their file, environment and when they were last saved, to open, rename or delete; **New workspace** starts one from the example. Workspaces are kept in `workspaces.json` in the app's data folder. Secret values are never saved, and neither are changes made for this session only in **Variables**.
- **Variables** next to the environment picker opens the chosen environment's variables to see and change. A change applies to runs at once, for this session only, and is marked **this session** (the toolbar button shows how many). Save one variable, or **Save all to file**, to make the change permanent; reset one, or **Reset all**, to go back to the file. Variables can also be added and removed, for the session or for good. Saving writes the environment's own file in its own format (`.bru`, Postman export, JSON or YAML), keeping a `.bru` file's disabled lines and a Postman export's other fields; an environment that came with a collection is saved to `environments/NAME.yaml` next to the test file, or asks where. Secrets stay masked, and their values are never written to a file.

## 1.4.0 (2026-11-01)

### Desktop app

- The Flow tab has an **All steps** switch that turns every step on, or, when they are all on, turns them all off. It replaces the **Turn all on** button.
- The layout follows the system text size and display scaling. Text, icons, spacing and the results panel are sized in rem, so a larger text setting scales the whole app evenly instead of only part of it. The header and the editor toolbar wrap onto more lines instead of pushing **Run once** and **Load test** off screen. The results panel stays at least 18 rem wide and always leaves the editor at least 26 rem; when the window is too small for both they share it. The Flow tab puts the Set aside tray under the flow when it is narrow, and step rows, run results and load test figures wrap instead of overlapping.

### Flows

- Steps can cache their response with `cache: true`. A cached step is sent once; later runs and load test iterations reuse the response (checks, extraction and test scripts still run on it) until the cache is cleared. Only passing responses are kept, one per distinct request. In a load test, cached steps are prerequisites (like a login): they run once before the load starts and stay out of the metrics and thresholds; reused responses are counted apart from requests. Files without `cache` run as before.
- Desktop app: turn caching on or off per step in the Flow tab (database icon), the Steps tab and the load test setup dialog. Steps with a cached response show **cached**; clear one step's cache there, or the whole flow's with **Clear cache**. Results mark steps that came from the cache.

## 1.3.1 (2026-11-01)

### Downloads

- Each release has a `Stormix_<version>_x64_installer.zip` for Windows: the setup `.exe` and the `.msi` in one zip, with a short README, for places that only take or let through `.zip` downloads.

## 1.3.0 (2026-11-01)

### Desktop app

- **Load test** opens a setup dialog first. It lists the flow's endpoints, all selected, with a checkbox each and one to select or clear them all; it warns when a selected step uses a variable only a left-out step extracts. The load profile and thresholds are edited there too and saved into the test file. **Run** closes the dialog and starts the test with the selected steps; **Cancel** closes it. A file without a `load` section can now be load tested: the dialog starts from 10 iterations/s for 30 s.
- The per-step table of a load test result sorts by any column (click a header; again to flip, a third time for flow order) and filters by step name, failing steps only, and a minimum p95.

### Flows

- Steps can be turned off with `enabled: false`. A turned off step keeps its place but is not sent by runs or load tests, and does not appear in results. Steps can also be moved under `flow.set_aside`, out of the flow altogether, without deleting them.
- Desktop app: a **Flow** tab shows the steps as a diagram. Turn steps on and off, drag them to reorder or to a **Set aside** tray (and back), duplicate, delete (with undo) or add a step between two others. The load test setup dialog leaves out steps that are turned off. Steps show their last run result, and a step warns when a variable it uses comes from a step that is turned off, set aside or now runs after it.

## 1.2.0 (2026-11-01)

### Desktop app

- The sidebar is a narrow column of icons; each one's label shows on hover.
- The results panel on the right of the Test file screen can be hidden with the toggle at the end of the editor toolbar, and resized by dragging its edge (arrow keys work too; double-click resets it). Its width and state are remembered. It opens by itself when a run starts, and while hidden the toggle shows a dot when there are errors or failures.

### Environments

- Desktop app: **Import env** adds an environment from a file of its own: a YAML or JSON map, a Postman environment export or a Bruno `.bru` environment. Before, environments came only from a Bruno collection.
- Desktop app: a **Secrets** button asks for the values of an environment's secrets (Bruno's `vars:secret`), the app's `--var`. The values stay in memory only.
- Desktop app: environments are no longer cleared when you open a file or start from the example. Opening a test file also loads the environments in the `environments/` folder next to it. Any environment can be removed from the list.
- `stormix import -o FILE` writes the collection's environments to `environments/NAME.yaml` next to the test file, and `--env NAME` finds them there. Secret names are kept under `$secrets`.

### Scripts

- The script time limit (`--script-timeout`, 5 s by default) counts running time only. Waiting on `bru.sleep` and on requests sent with `sendRequest` no longer counts, so retry loops work in the desktop app too. Those waits are capped at 5 minutes per script.

## 1.1.1 (2026-11-01)

### Scripts

- Scripts run as async functions, as in Bruno and Postman, so `await` at the top level works. Collections that used it failed before with "SyntaxError: expecting ';'". A rejected `await` becomes the script's error, and a script that waits on something that never settles says so.
- `bru.sendRequest` and `pm.sendRequest` send requests from a script, with the run's client settings and within the script's time limit. `bru.sendRequest` resolves like axios (`status`, `statusText`, `headers`, `data`); `pm.sendRequest` takes a URL or a Postman request, with a callback or as a promise.
- `bru.sleep(ms)` waits, never past the script's time limit.
- A `Buffer` for encoding helpers: `Buffer.from(value, enc).toString(enc)` with utf8, base64, base64url, hex, latin1/binary and ascii, plus `isBuffer`, `byteLength` and `concat`.
- `req.getBody({ raw: true })` returns the body's raw text.

## 1.1.0 (2026-10-31)

### Desktop app

- **Auto-update.** At launch the app checks the latest GitHub release and, when there is a newer version, offers to install it and restart. Update bundles are signed, and the app only installs ones signed with the project's key. Updates start working from 1.1.0; people on 1.0 download 1.1 by hand once.
- The YAML tab is a code editor (CodeMirror): highlighting, line numbers, folding, search, and errors underlined in place as you type. Syntax errors are found on each keystroke; format errors (an unknown key, a wrong method, a bad value) and warnings from the validator are placed on the key or value they are about. The status bar counts problems and jumps to the next one (F8). Ctrl/Cmd+S saves.
- Completion of the test file's keys where the cursor is, of methods, thresholds, and `{{variables}}` (the flow's, extracted ones, the chosen environment's and generated ones).
- `{{variables}}` are coloured in the steps editor and the YAML editor (defined, set at run time by an extraction or a script, generated, or undefined), and hovering one shows its value and where it comes from, including what the last run extracted.
- Each HTTP method has its own colour in the method selector and wherever a method is shown.
- Fixed: switching a body between none, json, raw and form in the steps editor dropped its content, for example a Bruno JSON body imported as raw. JSON text now carries over between json and raw, each kind remembers its content, and templated JSON that does not parse yet stays raw with a note.
- A **Details** button on each step of a run, and on each of a load test's most common failures, opens the failed checks, the error, the request as sent (headers and body) and the response as received, with JSON bodies indented and a **Copy as cURL** button.

### Engine

- Each step result can carry its `exchange`: request headers and body as sent and the response status text, headers and body, bodies cut at 64 KB. The app keeps it for every step; load tests and the CLI keep it only for failed steps, so a `--format json` report shows what a failing request sent and got back.
- Load reports carry `samples`: the first failure of each step, with its exchange. Runs saved by 1.0 still open.

## 1.0.0

The first stable release: one engine for API regression runs and load tests, in a desktop app for macOS, Windows and Linux and in the `stormix` CLI.

### Test files and runs

- YAML test files with a flow of chained requests, variables, extraction (JSONPath, header, regex) and assertions (status, duration, header, JSON, body). See [Test files](docs/TEST_FILE.md).
- `stormix run` sends each step once and reports every check, as text, JSON or JUnit XML.
- HTTP/1.1 and HTTP/2 over rustls, generated values such as `{{$guid}}` and `{{$timestamp}}`, and per-request timeouts.

### Collections

- Postman v2.0 and v2.1 collections and Bruno collection folders run as they are, environments included.
- Pre-request and test scripts run in an embedded, sandboxed QuickJS engine with the `pm.*` and `bru.*` APIs, a Chai-style `expect` and Bruno's declarative `assert` blocks.
- `stormix import` turns a collection into a test file. What does not carry over is reported, never dropped silently. See [Compatibility](docs/COMPATIBILITY.md).

### Load tests

- Constant-rate and ramping open models, and a virtual-user closed model.
- HDR latency histograms (p50 to p99, min, avg, max), per-step figures, the most common failures and a per-second timeline.
- Thresholds on latency, error rate, check rate and throughput set the exit code, so a CI job fails when they do.
- On the same machine, Stormix sent 42.7k requests a second against k6's 22.3k at 50 virtual users, using 13 MB of memory against 153 MB (`bench/compare.sh`, run in CI).

### Desktop app

- Import Postman and Bruno collections, pick an environment, and open or save test files.
- Edit flows as steps (method, URL, headers, body, expected status, load profile, thresholds) or as YAML, with validation as you type.
- **Run once** for a functional run, **Load test** with a live chart of requests, failures and p95.
- Run history with regression diffs: which steps broke or were fixed, which checks changed, and how latency and throughput moved between two load tests.
- Export any run as an HTML report, JSON or JUnit XML.

### Reports

- Self-contained HTML reports, with no scripts or external files, from `--html` on `run` and `load` and from the app.

### Known limits

- Installers are not signed yet.
- `pm.sendRequest`, `require`, OAuth 2 and digest auth, file uploads, gRPC and WebSocket are not supported yet.
- Editing a flow in the Steps tab rewrites its YAML, so comments are dropped.
