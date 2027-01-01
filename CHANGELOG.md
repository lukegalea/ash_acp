<!-- SPDX-FileCopyrightText: 2026 Luke Galea -->

<!-- SPDX-License-Identifier: MIT -->

# Changelog

## Unreleased

* Lock ash 3.43.2 for this repository's own builds, past their published advisories. The requirements in
  `mix.exs` are unchanged: a host takes the fixes in its own lock.

Requires Elixir 1.20 or later.

* `AshAcp.config/1` reads app env through `ScopedEnv.get_env/3` ([scoped_env](https://github.com/lukegalea/scoped_env)), which is `Application.get_env/3` outside a test build. A host whose test build sets `config :scoped_env, process_overrides?: true` can set an `:ash_acp` key for one test with `ScopedEnv.Test.put_env/3`, so that test can run async.
* Clear every `mix hex.audit` advisory: lock ash 3.39.1 and the packages it forces (EEF-CVE-2026-126333, EEF-CVE-2026-135701, EEF-CVE-2026-137159, EEF-CVE-2026-140867, EEF-CVE-2026-140436).

## 0.5.0 (2026-11-06)

* **Optional `:kind_resolver` config (additive).** An `AshAcp.KindResolver`
  module whose `kind(resource, action)` names the ACP tool kind of an action
  whose spec sets no `:kind`: the prompt path, a prebuilt action input, and
  an extension method's `{:request_permission, spec}` that names
  `:resource` and `:action`. `nil` keeps the default. A spec's own `:kind`
  still wins. With no resolver configured every kind, and every golden
  fixture, is unchanged. A resolver that returns something other than an
  ACP tool kind, or raises, fails the request with `-32603` and the action
  does not run.

## 0.4.0 (2026-11-01)

* **`:permission_options` config.** Names the ACP `PermissionOptionKind`s a
  `session/request_permission` offers, in order (`allow_once`,
  `allow_always`, `reject_once`, `reject_always`; strings or atoms). The
  default is unchanged: `allow_once`, `allow_always`, `reject_once`. A host
  whose approval resource cannot remember a standing grant can leave
  `allow_always` out instead of treating it as once. An unknown kind raises
  `ArgumentError` from `AshAcp.config/1`. `AshAcp.permission_options/1`
  builds the wire options.

## 0.3.1 (2026-10-15)

* **Fix: the up-front check no longer refuses an actor's own update or
  destroy.** 0.3.0 checked an extension call's update or destroy with
  `Ash.can/3` against a blank struct of the resource, and a filter policy
  (`owner_id == ^actor(:id)`, a team or tenant scope) is definitely false
  against nil columns — so a write the actor was allowed to make was refused
  without anyone being asked. An update or destroy is now checked only when
  the spec carries the `:record` it will change; without one the approval
  seam decides, as before 0.3.0. Creates, generic actions and reads are
  unchanged.

## 0.3.0 (2026-10-15)

Fixes from a low-privilege run (a user who is neither an administrator nor
the operator).

* **Protocol change — `_a2ui/action` gains a `failed` outcome.**
  `A2uiActionResult.outcome` is now `"applied" | "denied" | "failed"`
  (`priv/acp_schema/ash_ext.json`). `failed` requires
  `error: {kind, message}` — `kind` is `"forbidden"`, `"invalid"` or
  `"error"`, `message` a short human sentence (no record contents, input
  values, stack traces or credentials; the schema forbids extra keys). The
  other outcomes must not carry `error`. `applied` means the write
  succeeded — a refused, invalid or errored write used to be reported as
  `applied`. Hosts build the failure with the new
  `AshAcp.ExtMethods.action_failed/2` (and `failure/2`), which classifies an
  Ash error by class and never copies its message. Clients should treat
  `failed` as "nothing (or not all of it) happened". A `failed` result also
  settles the client's pending tool call as `failed`.
* **A write the actor cannot do is refused before anyone is asked.** Before
  `AshAcp.PermissionRequest.request/3`, the server checks the action with
  `Ash.can/3` — the session actor, the spec's tenant and the same action
  input or query the run uses (`maybe_is: :maybe`, `run_queries?: false`).
  A definite `false` ends the prompt turn `refusal` with a failed
  `"Not permitted"` tool call update: no approval is recorded and no
  `session/request_permission` is sent. `:maybe`, errors and raises fall
  through to the old flow, and the run itself is still `authorize?: true`.
  Consequential extension calls get the same check when their spec names
  `:resource`/`:action` (plus the `:inputs`/`:tenant` the handler will use);
  a refusal re-calls `handle/3` with `permission: :denied` and the new
  `ctx.denied_by: :policy`.
* **Behaviour change: a policy refusal at execution is no longer put back to
  the client.** It used to become a second `session/request_permission`
  bound to the synthetic ref `{:ash_denied, resource, action}` — which,
  with the default `resolve/3`, re-ran the action, was refused again and
  asked again, forever. The turn now ends `refusal` with the announced tool
  call failed `"Not permitted"`. The synthetic ref is gone; `resolve/3`
  only ever sees refs `request/3` returned, and a catch-all `{:denied}` for
  anything else stays correct.
* `ctx.denied_by` (`AshAcp.ExtMethods`): with `permission: :denied`, who
  said no — `:policy`, `:host` (`request/3` returned `{:denied}`) or
  `:client` (the person rejected or cancelled, or `resolve/3` denied).
* **`mix ash_acp.stdio` sends the palette.** `candidate_actions` may be an
  `{m, f, a}` or a zero-arity function, evaluated whenever a palette is
  built. The stdio task configures the server from app env alone, so a host
  whose palette is computed at runtime (and passed a hand-built config to
  its other transports) sent an empty `available_commands_update`; naming
  the provider in app env now gives every transport the same palette after
  `session/new`, after the `session/load` replay and at turn end. A failing
  provider is logged and sends an empty palette rather than breaking the
  session.

## 0.2.0 (2026-10-12)

* **Extension methods.** `AshAcp.ExtMethods` (optional, `config :ash_acp,
  ext_methods: ...`) routes `_`-prefixed JSON-RPC methods to the host with
  the session's actor. Consequential calls return `{:request_permission,
  spec}`: the host's `AshAcp.PermissionRequest` decides, a pending decision
  becomes `session/request_permission`, and the handler answers once the
  outcome is known. Advertised under `agentCapabilities._meta.ash`
  (mirrored at the initialize result's `_meta.ash`). The shared `ash`
  conventions (`_ash/surfaces/list`, `_ash/surface/open`, `_a2ui/action`)
  are specified in `priv/acp_schema/ash_ext.json` and conformance-tested.
* `available_commands_update` is sent right after `session/new` and after the
  `session/load` transcript replay, not only at turn end. On `session/load`
  it carries the session's last surface (`_meta.a2ui`); the provider is told
  why it is asked (`meta.reason`: `:session_new | :session_load | :turn_end`).
* `session/list` when the store exports the optional `list/1`, advertised as
  `sessionCapabilities.list`; foreign sessions are dropped.
* `AshAcp.Updates` — builders for `agent_message_chunk`,
  `agent_thought_chunk`, `user_message_chunk`, `plan`,
  `available_commands_update` and `session_info_update`.
* Fix: `AshAcp.config/0` carries `candidate_actions` (default `[]`),
  `ext_methods` and `authenticate`; previously the documented
  `candidate_actions` was silently dropped.
* Fix: the stdio log handler. `level` was passed inside `logger_std_h`'s own
  config, which rejects it — the default handler was removed and never
  re-added. It is now a handler key; `mix ash_acp.stdio` diverts logging
  before the host boots. `AshAcp.Endpoint.keep_stdout_pure/0` is public.
* Hardening: a prompt or extension call naming a session that is not cached
  on the connection is loaded and refused (`-32002`) when it belongs to
  another authenticated actor.
* **Breaking:** the deprecated `update.surface` alias is gone; read
  `update._meta.a2ui`.

## 0.1.2 (2026-10-06)

* Decimals serialize as exact strings (`Decimal.to_string/1`) — never as
  floats, which silently change money values (iron law #04). Money-shaped
  structs (ash_money) serialize as `{"amount": string, "currency": string}`.
* `session/load` is owner-checked: with `AshAcp.Authenticator` configured,
  a session whose stored actor differs from the authenticated actor is
  rejected with `-32002` ("Resource not found"). `session/new` passes the
  authenticated actor to the store under `"actor"` in `init`.

## 0.1.1 (2026-10-06)

Live-verification hardening.

* Read actions are dispatched as reads: `Ash.Query.for_read` + `Ash.read/2`
  with the session actor and `authorize?: true`; results stream as a
  `session/update` carrying the first 50 rows plus the total count.
  `tenant:` on the action spec passes through to Ash. `:create`/`:update`/
  `:destroy` answer with a `-32603` wire error instead of crashing.
* `handle_message/2` never raises: seam crashes become `-32603` plus a
  `Logger.error` with the stacktrace.
* Contract-violating `AshAcp.PermissionRequest.request/3` / `resolve/3`
  returns fail the affected prompt with `-32603` and log the misbehaving
  module (previously a bare `:approved` left the turn silently unresolved).
* `AshAcp.Authenticator` (optional): `authenticate/1` gates
  `initialize`/`session/new`/`session/load` and its actor becomes the
  session's actor; `{:error, _}` rejects with `-32000`.
* `AshAcp.Plug` requires `secret_key_base` and a signed
  `x-acp-connection` token (`Plug.Crypto.MessageVerifier`); invalid tokens
  get `401`.
* stdio: `run_stdio/1` diverts logger output and the group leader to
  stderr — stdout carries nothing but ndjson.
* A2UI payloads are carried under `update._meta.a2ui` (`update.surface`
  kept as a deprecated alias for one release).
* Golden fixtures validate against the vendored ACP v1 schema
  (`priv/acp_schema/`, ex_json_schema).

## 0.1.0 (2026-10-06)

Initial release.

* ACP v1 server wire adapter: `initialize`, `session/new`, `session/load`,
  `session/prompt`, `session/cancel`; streamed `session/update` and
  outbound `session/request_permission` (`AshAcp.acp_version/0` pins the
  protocol version).
* Pure protocol core (`AshAcp.Server.handle_message/2`), testable without IO.
* Transports: `AshAcp.Endpoint` (ndjson stdio) and `AshAcp.Plug` (ndjson
  HTTP for host Phoenix endpoints).
* Host seams: `AshAcp.SessionStore`, `AshAcp.PromptTarget`,
  `AshAcp.PermissionRequest` (ADR 0015), optional `AshAcp.SurfaceProvider`.
* Per-actor action-surface pruning with `Ash.can?/3`
  (`AshAcp.AvailableActions`).
* Golden wire fixtures under `priv/acp_fixtures/`.
