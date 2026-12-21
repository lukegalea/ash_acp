# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshAcp.ConfigOverrideTest do
  @moduledoc """
  `AshAcp.config/1` reads app env through `ScopedEnv`, so a test sets a key for its own process
  tree and runs async, and an override given to `config/1` still wins over it.
  """

  use ExUnit.Case, async: true

  test "a test's own setting reaches config/0, and only its process tree sees it" do
    ScopedEnv.Test.put_env(:ash_acp, :candidate_actions, [{FakeHost.Note, :summarize}])

    assert AshAcp.config().candidate_actions == [{FakeHost.Note, :summarize}]

    assert Task.await(Task.async(fn -> AshAcp.config().candidate_actions end)) ==
             [{FakeHost.Note, :summarize}]

    other =
      spawn_link(fn ->
        receive(do: ({:ask, from} -> send(from, AshAcp.config().candidate_actions)))
      end)

    send(other, {:ask, self()})
    assert_receive []
  end

  test "an override passed to config/1 wins over the test's setting" do
    ScopedEnv.Test.put_env(:ash_acp, :ext_methods, FakeHost.ExtMethods)

    assert AshAcp.config(ext_methods: AshAcp.ConfigOverrideTest).ext_methods ==
             AshAcp.ConfigOverrideTest
  end
end
