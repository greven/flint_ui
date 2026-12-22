defmodule FlintUI.HelpersTest do
  # The configured translator lives in the application environment, so this
  # module must not run alongside the async component tests that render fields.
  use ExUnit.Case, async: false

  alias FlintUI.Helpers

  def translate_tuple({message, _opts}), do: "translated " <> message

  def translate_with_args({message, opts}, prefix), do: prefix <> message <> inspect(opts)

  setup do
    keys = [:translate_error, :gettext_backend, :gettext_domain, :helpers]
    previous = Map.new(keys, &{&1, Application.get_env(:flint_ui, &1)})

    on_exit(fn ->
      Enum.each(previous, fn
        {key, nil} -> Application.delete_env(:flint_ui, key)
        {key, value} -> Application.put_env(:flint_ui, key, value)
      end)
    end)

    :ok
  end

  test "passes binary messages through unchanged" do
    assert Helpers.translate_error("is invalid") == "is invalid"
    assert Helpers.translate_errors(["is invalid", "is taken"]) == ["is invalid", "is taken"]
  end

  test "interpolates raw error tuples by default" do
    assert Helpers.translate_error({"should be at most %{count} characters", count: 5}) ==
             "should be at most 5 characters"
  end

  test "uses a configured module and function" do
    Application.put_env(:flint_ui, :translate_error, {__MODULE__, :translate_tuple, []})

    assert Helpers.translate_errors([{"raw", []}]) == ["translated raw"]
  end

  test "supports a configured module with extra arguments" do
    Application.put_env(:flint_ui, :translate_error, {__MODULE__, :translate_with_args, ["> "]})

    assert Helpers.translate_errors([{"raw", [count: 2]}]) == ["> raw[count: 2]"]
  end

  test "supports a configured function" do
    Application.put_env(:flint_ui, :translate_error, fn {message, _opts} -> "fn " <> message end)

    assert Helpers.translate_errors([{"raw", []}]) == ["fn raw"]
  end

  test "returns every translated error for a field" do
    errors = [
      email: {"can't be blank", []},
      name: {"is invalid", []}
    ]

    assert Helpers.translate_errors(errors, :email) == ["can't be blank"]
  end

  test "returns an empty list for a non-list" do
    assert Helpers.translate_errors(nil) == []
    assert Helpers.translate_errors(nil, :email) == []
  end
end
