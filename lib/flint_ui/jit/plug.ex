defmodule FlintUI.JIT.Plug do
  @moduledoc """
  Serves the runtime JIT stylesheet at `/flint/jit.css`.

  In development the plug fingerprints the configured sources and recompiles
  when they change. In a release, where sources are usually absent, it serves
  the artifact written by `mix flint.jit`.
  """

  @behaviour Plug

  import Plug.Conn

  alias FlintUI.JIT
  alias FlintUI.JIT.{Config, Sources}

  @path "/flint/jit.css"
  @cache_key {__MODULE__, :cache}

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{method: "GET", request_path: @path} = conn, _opts) do
    config = Config.load()

    cond do
      not Config.enabled?(config) -> not_found(conn)
      true -> serve(conn, config)
    end
  end

  def call(conn, _opts), do: not_found(conn)

  defp serve(conn, config) do
    case stylesheet(config) do
      {:ok, css} -> send_css(conn, css)
      :error -> not_found(conn)
    end
  end

  defp stylesheet(config) do
    sources = Sources.expand(config.sources)

    if sources == [] do
      artifact()
    else
      plugin_keys = Enum.map(config.plugins, & &1.cache_key())
      fingerprint = Sources.fingerprint(config.sources, plugin_keys)

      case :persistent_term.get(@cache_key, nil) do
        %{fingerprint: ^fingerprint, css: css} ->
          {:ok, css}

        _ ->
          css = JIT.build(config)
          :persistent_term.put(@cache_key, %{fingerprint: fingerprint, css: css})
          {:ok, css}
      end
    end
  end

  defp artifact do
    candidates =
      [Path.join(File.cwd!(), "priv/flint/jit.css")] ++
        Enum.map(Application.loaded_applications(), fn {app, _desc, _vsn} ->
          Application.app_dir(app, "priv/flint/jit.css")
        end)

    case Enum.find(candidates, &File.regular?/1) do
      nil -> :error
      path -> {:ok, File.read!(path)}
    end
  end

  defp send_css(conn, css) do
    etag = ~s(") <> Base.encode16(:crypto.hash(:sha256, css), case: :lower) <> ~s(")

    conn =
      conn
      |> put_resp_header("content-type", "text/css; charset=utf-8")
      |> put_resp_header("cache-control", "no-cache")
      |> put_resp_header("etag", etag)

    if etag in get_req_header(conn, "if-none-match") do
      send_resp(conn, 304, "")
    else
      send_resp(conn, 200, css)
    end
  end

  defp not_found(conn), do: send_resp(conn, 404, "Not found")
end
