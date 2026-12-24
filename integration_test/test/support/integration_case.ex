defmodule FlintUI.IntegrationCase do
  @moduledoc """
  Helpers for running consumer-level tests in disposable Phoenix applications.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      import FlintUI.IntegrationCase

      @moduletag :integration
      @moduletag timeout: 300_000
    end
  end

  def root_path, do: Path.expand("../../..", __DIR__)
  def integration_path, do: Path.expand("../..", __DIR__)

  def prepare_npm_tarball do
    unless File.exists?(Path.join(root_path(), "priv/static/flint.css")) and
             File.exists?(Path.join(root_path(), "priv/static/flint.js")) do
      raise "FlintUI assets are missing. Run `mise exec -- mix setup` in integration_test first."
    end

    tmp = temporary_directory("flint-ui-npm-pack")

    args = [
      "pack",
      "--json",
      "--ignore-scripts",
      "--pack-destination",
      tmp,
      root_path()
    ]

    json = run!(root_path(), "npm", args, [], false)

    filename =
      case JSON.decode!(json) do
        [%{"filename" => filename}] -> Path.basename(filename)
        other -> raise "unexpected npm pack response: #{inspect(other)}"
      end

    tarball = Path.join(tmp, filename)

    unless File.exists?(tarball) do
      raise "npm pack did not create #{tarball}"
    end

    %{tmp: tmp, tarball: tarball}
  end

  def with_host_app(tarball, fun) do
    tmp = temporary_directory("flint-ui-host")

    try do
      app = Path.join(tmp, "host_app")
      generate_host_app(app)
      add_local_dependencies(app)
      copy_integration_dependencies(app)
      mix!(app, ["deps.get", "--locked"])
      install_npm_dependencies(app, tarball)
      write_host_file!(app, "assets/css/app.css", "/* Integration host styles. */\n")
      mix!(app, ["flint.setup", "--yes"])
      migrate_generated_core_components(app)
      fun.(app)
    after
      File.rm_rf!(tmp)
    end
  end

  def mix!(cwd, args), do: run!(cwd, "mix", args, [{"MIX_ENV", "test"}])

  def run!(cwd, command, args, env \\ [], stderr_to_stdout \\ true) do
    {output, exit_status} =
      System.cmd(command, args,
        cd: cwd,
        env: env,
        stderr_to_stdout: stderr_to_stdout
      )

    if verbose?() do
      IO.puts("\n$ #{command} #{Enum.join(args, " ")}\ncd: #{cwd}\n#{output}")
    end

    if exit_status != 0 do
      raise """
      Command failed with status #{exit_status}: #{command} #{Enum.join(args, " ")}
      cd: #{cwd}

      #{output}
      """
    end

    output
  end

  def read_host_file!(app, relative), do: app |> Path.join(relative) |> File.read!()

  def write_host_file!(app, relative, content) do
    path = Path.join(app, relative)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, content)
  end

  def append_host_file!(app, relative, content) do
    path = Path.join(app, relative)
    File.write!(path, File.read!(path) <> content)
  end

  defp generate_host_app(app) do
    run!(
      root_path(),
      "mix",
      [
        "phx.new",
        app,
        "--app",
        "host_app",
        "--module",
        "HostApp",
        "--no-ecto",
        "--no-mailer",
        "--no-dashboard",
        "--no-gettext",
        "--no-tailwind",
        "--no-install",
        "--no-version-check",
        "--no-agents-md"
      ],
      [{"MIX_ENV", "dev"}]
    )
  end

  defp copy_integration_dependencies(app) do
    for path <- ~w(mix.lock deps _build) do
      source = Path.join(integration_path(), path)

      unless File.exists?(source) do
        raise "integration dependency #{path} is missing. Run `mise exec -- mix setup` in integration_test first."
      end

      File.cp_r!(source, Path.join(app, path))
    end
  end

  defp add_local_dependencies(app) do
    path = Path.join(app, "mix.exs")
    source = File.read!(path)
    marker = "\n    ]\n  end\n\n  # Aliases"

    replacement =
      ",\n      {:flint_ui, path: #{inspect(root_path())}},\n" <>
        "      {:igniter, \"~> 0.8\"}\n    ]\n  end\n\n  # Aliases"

    unless String.contains?(source, marker) do
      raise "could not add local dependencies to the generated host mix.exs"
    end

    File.write!(path, String.replace(source, marker, replacement, global: false))
  end

  # Phoenix's generated components are migrated explicitly after setup, as its notice directs.
  defp migrate_generated_core_components(app) do
    path = Path.join(app, "lib/host_app_web.ex")
    source = File.read!(path)

    updated =
      Regex.replace(~r/^[ \t]*import HostAppWeb\.CoreComponents\n/m, source, "")

    if updated == source do
      raise "could not migrate the generated CoreComponents import"
    end

    File.write!(path, updated)
    remove_generated_flash_group(app)
    migrate_generated_flash_group_calls(app)
  end

  defp migrate_generated_flash_group_calls(app) do
    path = Path.join(app, "lib/host_app_web/controllers/page_html/home.html.heex")
    source = File.read!(path)
    updated = String.replace(source, "Layouts.flash_group", "FlintUI.flash_group")

    if updated == source do
      raise "could not migrate the generated Layouts.flash_group call"
    end

    File.write!(path, updated)
  end

  defp remove_generated_flash_group(app) do
    path = Path.join(app, "lib/host_app_web/components/layouts.ex")
    lines = path |> File.read!() |> String.split("\n", trim: false)

    definition =
      Enum.find_index(lines, &(&1 == "  def flash_group(assigns) do")) ||
        raise "could not find the generated Layouts.flash_group/1"

    previous_end =
      case lines
           |> Enum.take(definition)
           |> Enum.reverse()
           |> Enum.find_index(&(&1 == "  end")) do
        nil -> raise "could not find the start of the generated Layouts.flash_group/1 migration"
        index -> definition - 1 - index
      end

    function_end =
      lines
      |> Enum.drop(definition + 1)
      |> Enum.find_index(&(&1 == "  end")) ||
        raise "could not find the end of the generated Layouts.flash_group/1"

    function_end = definition + 1 + function_end
    start = previous_end + 1
    {before, rest} = Enum.split(lines, start)
    {_removed, remaining} = Enum.split(rest, function_end - start + 1)
    File.write!(path, Enum.join(before ++ remaining, "\n"))
  end

  defp install_npm_dependencies(app, tarball) do
    assets = Path.join(app, "assets")

    run!(assets, "npm", [
      "install",
      "--no-package-lock",
      "--no-audit",
      "--no-fund",
      tarball,
      "esbuild@#{locked_esbuild_version()}"
    ])
  end

  defp locked_esbuild_version do
    lock =
      root_path()
      |> Path.join("assets/package-lock.json")
      |> File.read!()
      |> JSON.decode!()

    get_in(lock, ["packages", "node_modules/esbuild", "version"]) ||
      raise "could not find the locked esbuild version in assets/package-lock.json"
  end

  defp temporary_directory(prefix) do
    path =
      Path.join(
        System.tmp_dir!(),
        "#{prefix}-#{System.unique_integer([:positive, :monotonic])}"
      )

    File.mkdir_p!(path)
    path
  end

  defp verbose?, do: System.get_env("FLINT_INTEGRATION_VERBOSE") == "1"
end
