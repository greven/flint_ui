defmodule FlintUIDocs.Components do
  @moduledoc false

  alias FlintUI.Docs.Component

  @enabled [:button]

  def enabled, do: @enabled

  def enabled?(component) when is_atom(component), do: component in @enabled

  def all, do: Enum.map(@enabled, &Component.fetch!/1)

  def fetch(component) when is_atom(component) do
    if enabled?(component) do
      Component.fetch(component)
    else
      {:error, {:unknown_component, component}}
    end
  end

  def fetch_by_route(path) when is_binary(path) do
    Enum.find_value(@enabled, {:error, {:unknown_component_route, path}}, fn component ->
      if path == route(component), do: fetch(component)
    end)
  end

  def fetch_by_route!(path) when is_binary(path) do
    case fetch_by_route(path) do
      {:ok, document} ->
        document

      {:error, reason} ->
        raise ArgumentError, "component documentation route failed: #{inspect(reason)}"
    end
  end

  def route(component, params \\ []) when is_atom(component) and is_list(params) do
    path = "/docs/components/#{component}"

    case URI.encode_query(params) do
      "" -> path
      query -> path <> "?" <> query
    end
  end

  @doc """
  Returns the Lucide icon for a `FlintUI.Meta` component type.

  Adding a type to `FlintUI.Meta` means adding its icon here; `NavTest` asserts
  every type is covered.
  """
  def type_icon(type) do
    %{
      element: "lucide-blocks",
      typography: "lucide-type",
      layout: "lucide-panel-left",
      action: "lucide-mouse-pointer-click",
      form: "lucide-square-pen",
      data: "lucide-chart-no-axes-column",
      feedback: "lucide-messages-square",
      navigation: "lucide-compass",
      overlay: "lucide-app-window",
      helper: "lucide-wrench"
    }
    |> Map.fetch!(type)
  end
end
