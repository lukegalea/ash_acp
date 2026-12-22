# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshAcp.SerialFilesGuardTest do
  @moduledoc """
  Stops new serial tests and node-global writes in async tests. A test file that is not
  `async: true` runs alone. The files serial today are the seed list below; it only shrinks. A new
  serial file must say, in a comment within 4 lines above `async: false`, which global resource
  forces it. The checks are `ScopedEnv.Guard`'s. Plain file reads, no database.
  """

  use ExUnit.Case, async: true

  @this_file "test/serial_files_guard_test.exs"

  # Serial test files today. Make one async, then delete its line.
  @serial_seed ~w(
    test/ash_acp/a2ui_action_outcome_test.exs
    test/ash_acp/endpoint_test.exs
    test/ash_acp/ext_methods_test.exs
    test/ash_acp/fixtures_test.exs
    test/ash_acp/kind_resolver_test.exs
    test/ash_acp/permission_test.exs
    test/ash_acp/plug_test.exs
    test/ash_acp/server_test.exs
    test/ash_acp/stdio_subprocess_test.exs
  )

  defp async?(path), do: path |> File.read!() |> ScopedEnv.Guard.async?()

  defp test_files do
    for path <- Path.wildcard("test/**/*_test.exs"), path != @this_file, do: path
  end

  defp serial_files, do: Enum.reject(test_files(), &async?/1)

  test "a serial test file is on the seed list or names the global resource that forces it" do
    undocumented =
      serial_files()
      |> ScopedEnv.Guard.undocumented_serial()
      |> Enum.map(&(&1 |> String.split(":", parts: 2) |> hd()))

    offences =
      for path <- serial_files(),
          path not in @serial_seed,
          not (File.read!(path) =~ "async: false" and path not in undocumented) do
        "#{path}: not `async: true`. Make it async, or write `async: false` with a comment " <>
          "within 4 lines above it naming the global resource"
      end

    assert offences == []
  end

  test "every serial seed entry is still a serial test file, so the list only shrinks" do
    offences =
      for path <- @serial_seed,
          reason = stale(path),
          do: "#{path}: #{reason}; delete it from the seed list"

    assert offences == []
  end

  test "an async test file writes no node-global state" do
    assert ScopedEnv.Guard.global_writes(test_files()) == []
  end

  defp stale(path) do
    cond do
      not File.exists?(path) -> "gone"
      async?(path) -> "now async"
      true -> nil
    end
  end
end
