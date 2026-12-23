<!--
SPDX-FileCopyrightText: 2026 Luke Galea

SPDX-License-Identifier: MIT
-->

# AshAcp

<!-- package-card:overview:start -->

Serve an Ash application to Agent Client Protocol clients over stdio or HTTP. Your modules hold sessions and approvals, and Ash policies decide every action.

- **Status:** early. 0.x and git only. The wire output of each flow is fixed by golden fixtures.
- **On the [spectrum](https://github.com/lukegalea/ash_enterprise/blob/main/docs/manifesto/08-models-observe-declarations-decide.md#the-spectrum):** underneath it: every rung uses this. It carries requests and answers between a client and your actions. It decides nothing.
- **Where it fits:** [the domain map](https://github.com/lukegalea/ash_enterprise/blob/main/docs/DOMAIN-MAP.md).

<!-- package-card:overview:end -->

## The idea in thirty seconds

[ACP](https://agentclientprotocol.com) is JSON-RPC 2.0 that a client uses to
talk to an agent: sessions, prompts, streamed updates and permission
requests. `AshAcp` is the server side for an Ash application. You say which
modules of yours store sessions, turn a prompt into an action and record
approvals:

```elixir
config :ash_acp,
  session_store: MyApp.AcpSessionStore,
  prompt_target: MyApp.AcpPromptTarget,
  permission_request: MyApp.AcpPermissionRequest,
  agent_info: %{name: "my_app", version: "1.0.0"}
```

Then run it on stdio with `mix ash_acp.stdio` or `AshAcp.run_stdio()`, or
over HTTP in a Plug router:

```elixir
forward "/acp", to: AshAcp.Plug, init_opts: [secret_key_base: secret]
```

Every action runs through Ash with the session's actor and
`authorize?: true`. There is no second authorization model: an approval lets
the attempt go ahead and your policies still decide it. A request that policy
already refuses ends the turn and is never put to the client.

## Installation

Not on Hex, and no version is tagged. As a git dependency:

```elixir
def deps do
  [
    {:ash_acp, github: "lukegalea/ash_acp"}
  ]
end
```

It needs Elixir 1.20 or later and Ash 3.39 or later. It needs no database of
its own. It pins `scoped_env` to a GitHub tag. The HTTP transport needs
`plug`, an optional dependency.

The HTTP transport requires an `x-acp-connection` header holding a token
minted with `AshAcp.Plug.connection_token/2`. A token names connection state;
it does not identify a person. Configure an `AshAcp.Authenticator` for that,
or run the server behind a trusted boundary.

## Works with

<!-- package-card:works-with:start -->

| With | You get | How it arrives | Where they join |
|---|---|---|---|
| `ash_a2ui` | A2UI surface descriptors your host builds travel on session updates, unchanged. | joined by the host, or by the other package | [code](lib/ash_acp/behaviours/surface_provider.ex) |
| `ash_agent` | A host can label tool calls and ask permission from an action's effects declaration, as ash_enterprise does. | joined by the host, or by the other package | [code](lib/ash_acp/behaviours/kind_resolver.ex) |

<!-- package-card:works-with:end -->

## What it adds

<!-- package-card:surfaces:start -->

| Surface | Kind |
|---|---|
| [`AshAcp.run_stdio/1`](lib/ash_acp/endpoint.ex) | stdio transport |
| [`mix ash_acp.stdio`](lib/mix/tasks/ash_acp.stdio.ex) | Mix task for the stdio transport |
| [`AshAcp.Plug`](lib/ash_acp/plug.ex) | HTTP transport |
| [Host behaviours](lib/ash_acp/behaviours/session_store.ex) | sessions, prompts, permissions, and optional authentication, surfaces, extension methods and tool kinds |
| [`AshAcp.AvailableActions`](lib/ash_acp/available_actions.ex) | the actions the actor may run |

<!-- package-card:surfaces:end -->

## See it working

<!-- package-card:journeys:start -->

A worked example that CI runs: [`test/ash_acp/server_test.exs`](test/ash_acp/server_test.exs).

<!-- package-card:journeys:end -->

## What it does not do

<!-- package-card:limits:start -->

- It ships no resources. Your application stores sessions and approvals.
- It has no `terminal/*` or filesystem methods.
- A prompt runs a generic or read action. Create, update and destroy are refused.
- It sends no updates while a long action runs; they arrive when the turn ends.
- Over HTTP, prompts run synchronously and a `session/cancel` in the same request does nothing.
- Without an `AshAcp.Authenticator` it authenticates nobody.

<!-- package-card:limits:end -->

## Guides

- [Protocol mapping and host seams](documentation/protocol-and-host-seams.md): each ACP method, each behaviour, the
  configuration keys, extension methods and the protocol pin.
- [Usage rules](usage-rules.md): how to integrate a host.
- [Changelog](CHANGELOG.md).

## Licence

MIT, see [LICENSE](LICENSE).
