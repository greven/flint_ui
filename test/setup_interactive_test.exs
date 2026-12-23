defmodule FlintUI.SetupInteractiveTest do
  use ExUnit.Case, async: false

  import Igniter.Test

  alias Mix.Tasks.Flint.Setup

  setup do
    previous_shell = Mix.shell()
    previous_jit = Application.get_env(:flint_ui, :jit)

    # A fresh app has no JIT config yet; the repo's own config must not leak in.
    Application.delete_env(:flint_ui, :jit)

    on_exit(fn ->
      Mix.shell(previous_shell)

      case previous_jit do
        nil -> Application.delete_env(:flint_ui, :jit)
        value -> Application.put_env(:flint_ui, :jit, value)
      end
    end)

    :ok
  end

  defp project(app_css \\ "") do
    phx_test_project()
    |> Igniter.create_new_file("assets/css/app.css", app_css, on_exists: :overwrite)
  end

  defp content(igniter, path) do
    igniter.rewrite
    |> Rewrite.source!(path)
    |> Rewrite.Source.get(:content)
  end

  defp answer(input), do: send(self(), {:mix_shell_input, :prompt, input})

  defp compose(igniter, argv, answers) do
    Mix.shell(Mix.Shell.Process)
    Enum.each(answers, &answer/1)
    Igniter.compose_task(igniter, Setup, argv)
  end

  test "Tailwind yes installs icon sets as vendor plugins and maps the tokens" do
    igniter =
      project()
      |> compose(["--interactive"], ["y", "1"])
      |> apply_igniter!()

    app_css = content(igniter, "assets/css/app.css")
    assert app_css =~ "--fl-color-primary"
    assert app_css =~ "@plugin"
  end

  test "Tailwind no registers icon sets as JIT plugins when setup enables JIT" do
    igniter =
      project()
      |> compose(["--interactive"], ["n", "2, 3"])
      |> apply_igniter!()

    assert_received {:mix_shell, :info, ["FlintUI setup"]}
    assert_received {:mix_shell, :info, ["Your setup:"]}
    assert_received {:mix_shell, :info, ["  Tailwind: no"]}
    assert_received {:mix_shell, :info, ["  Icon sets: Heroicons, Phosphor"]}
    assert_received {:mix_shell, :info, ["  Icons mode: JIT plugins"]}

    config = content(igniter, "config/config.exs")
    assert config =~ "mode: :jit"
    assert config =~ "icon_sets"
    assert config =~ "heroicons"
    assert config =~ "phosphor"

    app_css = content(igniter, "assets/css/app.css")
    refute app_css =~ "flint-heroicons.css"
    refute app_css =~ "--fl-color-primary"
  end

  test "--no-jit keeps icons on plain CSS imports" do
    igniter =
      project()
      |> compose(["--interactive", "--no-jit"], ["n", "1"])
      |> apply_igniter!()

    config = content(igniter, "config/config.exs")
    assert config =~ "mode: :static"
    refute config =~ "icon_sets"

    app_css = content(igniter, "assets/css/app.css")
    assert app_css =~ ~s(@import "./flint-lucide.css";)
  end

  test "empty answers take the defaults: detected Tailwind, Lucide, JIT" do
    igniter =
      project()
      |> compose(["--interactive"], ["", ""])
      |> apply_igniter!()

    config = content(igniter, "config/config.exs")
    assert config =~ "icon_sets"
    assert config =~ "lucide_icons"

    app_css = content(igniter, "assets/css/app.css")
    refute app_css =~ "flint-lucide.css"
    refute app_css =~ "--fl-color-primary"
  end

  test "an explicit --tailwind skips the question and 'none' skips icons" do
    igniter =
      project()
      |> compose(["--interactive", "--tailwind"], ["none"])
      |> apply_igniter!()

    app_css = content(igniter, "assets/css/app.css")
    assert app_css =~ "--fl-color-primary"
    refute app_css =~ "@plugin"
    refute app_css =~ "flint-lucide.css"
  end

  test "without --interactive no question is asked" do
    igniter =
      project()
      |> compose([], [])
      |> apply_igniter!()

    app_css = content(igniter, "assets/css/app.css")
    assert app_css =~ ~s(@import "flint_ui/flint.css";)
    refute Igniter.exists?(igniter, "assets/css/flint.css")
  end
end
