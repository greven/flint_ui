defmodule FlintUI.JIT.Plugins.Icons do
  @moduledoc false

  @prefixes %{
    heroicons: "hero",
    lucide_icons: "lucide",
    phosphor_icons: "ph",
    simple_icons: "si",
    flag_icons: "flag"
  }

  defmacro __using__(opts) do
    set = Keyword.fetch!(opts, :set)
    prefix = Map.fetch!(@prefixes, set)
    token = ~r/(?<![a-zA-Z0-9_-])(?:(?:[a-z0-9-]+(?:=[a-z0-9_-]+)?):)*#{prefix}-[a-z0-9-]+/

    quote do
      @behaviour FlintUI.JIT.Plugin

      @impl true
      def layer, do: :components

      @impl true
      def include_mode, do: :scan

      @impl true
      def extract(source) do
        unquote(Macro.escape(token)) |> Regex.scan(source) |> Enum.map(&hd/1)
      end

      @impl true
      def resolve(base) do
        if source_dir() do
          case unquote(set)
               |> FlintUI.Icons.generate_css(source_dir: source_dir(), classes: [base])
               |> FlintUI.JIT.CSS.parse() do
            # An empty match must fall through to the next plugin
            [] -> nil
            rules -> rules
          end
        end
      end

      @impl true
      def all do
        if source_dir() do
          unquote(set)
          |> FlintUI.Icons.generate_css(source_dir: source_dir())
          |> FlintUI.JIT.CSS.parse()
        else
          []
        end
      end

      @impl true
      def cache_key do
        case source_dir() do
          nil ->
            {unquote(set), nil}

          dir ->
            case File.stat(dir) do
              {:ok, stat} -> {unquote(set), stat.mtime, stat.size}
              _ -> {unquote(set), nil}
            end
        end
      end

      defp source_dir do
        config = Application.get_env(:flint_ui, :jit, [])
        overrides = Keyword.get(config, :icon_source_dirs, %{})

        dir =
          Map.get(overrides, unquote(set)) ||
            try do
              FlintUI.Icons.semantic_dir(unquote(set))
            rescue
              _ -> nil
            end

        if dir && File.dir?(dir), do: dir
      end
    end
  end
end

defmodule FlintUI.Icons.Heroicons do
  use FlintUI.JIT.Plugins.Icons, set: :heroicons
end

defmodule FlintUI.Icons.Lucide do
  use FlintUI.JIT.Plugins.Icons, set: :lucide_icons
end

defmodule FlintUI.Icons.Phosphor do
  use FlintUI.JIT.Plugins.Icons, set: :phosphor_icons
end

defmodule FlintUI.Icons.SimpleIcons do
  use FlintUI.JIT.Plugins.Icons, set: :simple_icons
end

defmodule FlintUI.Icons.Flags do
  use FlintUI.JIT.Plugins.Icons, set: :flag_icons
end
