defmodule FlintUIDocs.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    watcher =
      if Application.get_env(:flint_ui_docs, :theme_watcher, false) do
        [FlintUIDocs.ThemeWatcher]
      else
        []
      end

    children =
      [
        FlintUIDocsWeb.Telemetry,
        {DNSCluster, query: Application.get_env(:flint_ui_docs, :dns_cluster_query) || :ignore},
        {Phoenix.PubSub, name: FlintUIDocs.PubSub}
      ] ++ watcher ++ [FlintUIDocsWeb.Endpoint]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: FlintUIDocs.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    FlintUIDocsWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
