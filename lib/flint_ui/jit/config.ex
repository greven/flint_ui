defmodule FlintUI.JIT.Config do
  @moduledoc false

  @default_plugins [
    FlintUI.JIT.Plugins.Utilities,
    FlintUI.JIT.Plugins.SemanticIcons
  ]

  @icon_set_modules %{
    heroicons: FlintUI.Icons.Heroicons,
    lucide_icons: FlintUI.Icons.Lucide,
    phosphor_icons: FlintUI.Icons.Phosphor,
    simple_icons: FlintUI.Icons.SimpleIcons,
    flag_icons: FlintUI.Icons.Flags
  }

  def load(opts \\ []) do
    base = Application.get_env(:flint_ui, :jit, [])

    plugins =
      Keyword.get(opts, :plugins, Keyword.get(base, :plugins, @default_plugins))

    icon_sets =
      Keyword.get(opts, :icon_sets, Keyword.get(base, :icon_sets, %{}))

    plugins =
      (plugins ++ icon_set_modules(icon_sets))
      |> Enum.uniq()

    safelist =
      Keyword.get(opts, :safelist, Keyword.get(base, :safelist, []))
      |> Enum.concat(FlintUI.Helpers.safelist())
      |> Enum.uniq()

    %{
      mode: Keyword.get(opts, :mode, Keyword.get(base, :mode, :off)),
      runtime: Keyword.get(opts, :runtime, Keyword.get(base, :runtime, true)),
      sources: Keyword.get(opts, :sources, Keyword.get(base, :sources, ["lib"])),
      safelist: safelist,
      icon_sets: icon_sets,
      plugins: plugins
    }
  end

  def enabled?(config), do: config.mode in [:jit, :static]

  def icon_set_module(set), do: Map.get(@icon_set_modules, normalize_set(set))

  defp icon_set_modules(icon_sets) when is_map(icon_sets) do
    icon_sets
    |> Enum.filter(fn {_set, enabled?} -> enabled? end)
    |> Enum.map(fn {set, _} -> icon_set_module(set) end)
    |> Enum.reject(&is_nil/1)
  end

  defp icon_set_modules(icon_sets) when is_list(icon_sets) do
    icon_sets
    |> Enum.filter(fn
      {_set, enabled?} -> enabled?
      set -> is_atom(set)
    end)
    |> Enum.map(fn
      {set, _} -> icon_set_module(set)
      set -> icon_set_module(set)
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp icon_set_modules(_), do: []

  defp normalize_set(set) when set in [:lucide, :lucide_icons], do: :lucide_icons
  defp normalize_set(set) when set in [:phosphor, :phosphor_icons], do: :phosphor_icons
  defp normalize_set(set) when set in [:simple, :simple_icons], do: :simple_icons
  defp normalize_set(set) when set in [:flags, :flag_icons], do: :flag_icons
  defp normalize_set(set), do: set
end
