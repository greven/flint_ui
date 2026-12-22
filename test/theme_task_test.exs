defmodule FlintUI.ThemeTaskTest do
  use ExUnit.Case, async: false

  import Igniter.Test

  alias Mix.Tasks.Flint.Theme

  setup do
    previous = Application.get_env(:flint_ui, :jit)

    on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:flint_ui, :jit)
        value -> Application.put_env(:flint_ui, :jit, value)
      end
    end)
  end

  defp project do
    test_project()
    |> Igniter.create_new_file("assets/css/app.css", "@import \"./flint.css\";\n")
  end

  defp content(igniter, path) do
    igniter.rewrite
    |> Rewrite.source!(path)
    |> Rewrite.Source.get(:content)
  end

  defp compose(args), do: Igniter.compose_task(project(), Theme, args)

  test "refreshes the theme and leaves a JIT project's utilities alone" do
    Application.put_env(:flint_ui, :jit, mode: :jit, runtime: true)

    igniter = compose([]) |> apply_igniter!()

    assert content(igniter, "assets/css/flint.css") =~ "FlintUI theme"
    assert_unchanged(igniter, "config/config.exs")
    refute Igniter.exists?(igniter, "assets/css/flint-utilities.css")
  end

  test "refreshes the static utility sheet when the project uses it" do
    Application.put_env(:flint_ui, :jit, mode: :static, runtime: false)

    igniter = compose([]) |> apply_igniter!()

    assert content(igniter, "assets/css/flint-utilities.css") =~ "FlintUI utilities"
    assert content(igniter, "assets/css/app.css") =~ ~s(@import "./flint-utilities.css";)
    assert_unchanged(igniter, "config/config.exs")
  end

  test "an unconfigured project keeps the legacy static install" do
    Application.delete_env(:flint_ui, :jit)

    igniter = compose([]) |> apply_igniter!()

    assert content(igniter, "assets/css/flint-utilities.css") =~ "FlintUI utilities"
  end

  test "--no-jit switches to the static sheet" do
    igniter = compose(["--no-jit"]) |> apply_igniter!()

    assert content(igniter, "config/config.exs") =~ "mode: :static"
    assert content(igniter, "assets/css/flint-utilities.css") =~ "FlintUI utilities"
    assert content(igniter, "assets/css/app.css") =~ ~s(@import "./flint-utilities.css";)
  end

  test "--no-jit --no-import writes the sheet without importing it" do
    igniter = compose(["--no-jit", "--no-import"]) |> apply_igniter!()

    assert content(igniter, "assets/css/flint-utilities.css") =~ "FlintUI utilities"
    refute content(igniter, "assets/css/app.css") =~ "flint-utilities.css"
  end

  test "--no-utilities turns the utility layer off" do
    igniter = compose(["--no-utilities"]) |> apply_igniter!()

    assert content(igniter, "config/config.exs") =~ "mode: :off"
    refute Igniter.exists?(igniter, "assets/css/flint-utilities.css")
  end

  test "--jit --no-runtime wires the build-time JIT stylesheet" do
    igniter = compose(["--jit", "--no-runtime"]) |> apply_igniter!()

    config = content(igniter, "config/config.exs")
    assert config =~ "mode: :jit"
    assert config =~ "runtime: false"
    assert content(igniter, "assets/css/app.css") =~ ~s(@import "./flint-jit.css";)
  end

  test "--no-runtime without the JIT pipeline warns" do
    Application.put_env(:flint_ui, :jit, mode: :static, runtime: false)

    igniter = compose(["--no-runtime"])

    assert_has_warning(
      igniter,
      "`--runtime` only applies to the JIT pipeline; pass `--jit` to switch to it."
    )
  end

  test "--no-reset omits the reset and records the preference" do
    igniter = compose(["--no-reset"]) |> apply_igniter!()

    refute content(igniter, "assets/css/flint.css") =~ "text-size-adjust"
    assert content(igniter, "config/config.exs") =~ "reset: false"
  end
end
