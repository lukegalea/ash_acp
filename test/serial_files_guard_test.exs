# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshAcp.SerialFilesGuardTest do
  # The checks are ScopedEnv.Guard.Case's (plain file reads, no database). Every list only
  # shrinks: make a file async, or move its write to ScopedEnv.Test, then delete its line.
  use ScopedEnv.Guard.Case,
    # Serial test files when the guard went in.
    serial_seed: ~w(
      test/ash_acp/a2ui_action_outcome_test.exs
      test/ash_acp/endpoint_test.exs
      test/ash_acp/ext_methods_test.exs
      test/ash_acp/fixtures_test.exs
      test/ash_acp/kind_resolver_test.exs
      test/ash_acp/permission_test.exs
      test/ash_acp/plug_test.exs
      test/ash_acp/server_test.exs
      test/ash_acp/stdio_subprocess_test.exs
    ),
    # Writing helpers an async file may call, and why that is safe.
    helper_write_allow: %{
      {AshAcp.TestSupport.SchemaConformance, :validate_fixture} =>
        "memoises the resolved schema in :persistent_term: the same value for every test",
      {AshAcp.TestSupport.SchemaConformance, :validate_outbound} =>
        "memoises the resolved schema in :persistent_term: the same value for every test"
    }
end
