defmodule FlintUI.Docs.Links do
  @moduledoc """
  Resolves renderer-neutral guide and component links.

  Guide links use source-relative Markdown paths. Component links use base
  module references, which ExDoc also autolinks natively. External URLs and
  fragment-only links are left to the renderer.
  """

  alias FlintUI.Docs.Guides

  @doc """
  Resolves a canonical link for `:ex_doc` or `:docs_app`.

  Returns `:error` when the link is external, fragment-only, or unknown.
  """
  @spec resolve(String.t(), :ex_doc | :docs_app) :: {:ok, String.t()} | :error
  def resolve(link, renderer) when is_binary(link) and renderer in [:ex_doc, :docs_app] do
    {target, fragment} = split_fragment(String.trim(link))

    case guide_url(target, renderer) || component_url(target, renderer) do
      nil -> :error
      url -> {:ok, url <> fragment}
    end
  end

  def resolve(_link, _renderer), do: :error

  defp guide_url(target, renderer) do
    with %URI{scheme: nil, host: nil, path: path} <- URI.parse(target),
         true <- path == target and path != "",
         guide when is_map(guide) <- Guides.from_source(path) do
      case renderer do
        :ex_doc -> guide.id <> ".html"
        :docs_app -> guide.route
      end
    else
      _ -> nil
    end
  end

  defp component_url(target, renderer) do
    with [name] <-
           Regex.run(~r/^`?FlintUI\.Base\.([A-Z][A-Za-z0-9]*)`?$/, target,
             capture: :all_but_first
           ),
         component = Macro.underscore(name),
         true <- component_registered?(component) do
      case renderer do
        :ex_doc -> "FlintUI.Base.#{name}.html"
        :docs_app -> "/docs/components/#{component}"
      end
    else
      _ -> nil
    end
  end

  defp component_registered?(component) do
    Enum.any?(FlintUI.Base.components(), &(Atom.to_string(&1) == component))
  end

  defp split_fragment(link) do
    case String.split(link, "#", parts: 2) do
      [target, fragment] -> {target, "#" <> fragment}
      [target] -> {target, ""}
    end
  end
end
