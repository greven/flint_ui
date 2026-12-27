defmodule FlintUIDocs.ShellPlayground do
  @moduledoc """
  The pure composition layer behind the shell playground.

  Maps a playground config (a flat map of string values, so it round-trips
  through query params and localStorage) to the props of the styled `shell`,
  `header`, and the chrome around them, and renders the config back as a
  copy-pasteable HEEx snippet. Every row of the variation matrix in
  `design/shell-playground.md` must be expressible here with props alone; a
  row that cannot be expressed is a component gap.
  """

  # The config fields, in display and encoding order. Values are strings so a
  # config survives query params and localStorage unchanged.
  @fields [
    layout: ~w(page app),
    measure: ~w(fluid bleed inset-body inset-main),
    rails: ~w(none sidebar aside both),
    sidebar_position: ~w(start end),
    sidebar_size: ~w(sm md lg 320 20rem),
    aside_size: ~w(sm md lg 320 20rem),
    gap: ~w(none sm md lg),
    surface: ~w(solid soft strong transparent),
    sidebar_surface: ~w(solid transparent),
    aside_surface: ~w(solid soft strong transparent),
    dividers: ~w(true false),
    outline: ~w(true false),
    collapse: ~w(always sm md lg xl 2xl never),
    banner: ~w(false true),
    header: ~w(true false),
    external_bar: ~w(false true),
    footer: ~w(false true),
    sticky_header: ~w(false true)
  ]

  @field_keys Keyword.keys(@fields)
  @values Map.new(@fields)

  @defaults %{
    layout: "page",
    measure: "fluid",
    rails: "none",
    sidebar_position: "start",
    sidebar_size: "md",
    aside_size: "md",
    gap: "none",
    surface: "solid",
    sidebar_surface: "solid",
    aside_surface: "soft",
    dividers: "true",
    outline: "true",
    collapse: "lg",
    banner: "false",
    header: "true",
    external_bar: "false",
    footer: "false",
    sticky_header: "false"
  }

  @on_off %{"true" => "On", "false" => "Off"}

  @labels %{
    layout: %{"page" => "Page", "app" => "App"},
    measure: %{
      "fluid" => "Fluid",
      "bleed" => "Bleed",
      "inset-body" => "Inset body",
      "inset-main" => "Inset main"
    },
    rails: %{
      "none" => "None",
      "sidebar" => "Sidebar",
      "aside" => "Aside",
      "both" => "Sidebar + aside"
    },
    sidebar_position: %{"start" => "Start", "end" => "End"},
    sidebar_size: %{
      "sm" => "SM",
      "md" => "MD",
      "lg" => "LG",
      "320" => "320 px",
      "20rem" => "20 rem"
    },
    aside_size: %{
      "sm" => "SM",
      "md" => "MD",
      "lg" => "LG",
      "320" => "320 px",
      "20rem" => "20 rem"
    },
    gap: %{"none" => "None", "sm" => "SM", "md" => "MD", "lg" => "LG"},
    surface: %{
      "solid" => "Solid",
      "soft" => "Soft",
      "strong" => "Strong",
      "transparent" => "Transparent"
    },
    sidebar_surface: %{"solid" => "Solid", "transparent" => "Transparent"},
    aside_surface: %{
      "solid" => "Solid",
      "soft" => "Soft",
      "strong" => "Strong",
      "transparent" => "Transparent"
    },
    dividers: @on_off,
    outline: @on_off,
    collapse: %{
      "always" => "Always",
      "sm" => "SM",
      "md" => "MD",
      "lg" => "LG",
      "xl" => "XL",
      "2xl" => "2XL",
      "never" => "Never"
    },
    banner: @on_off,
    header: @on_off,
    external_bar: @on_off,
    footer: @on_off,
    sticky_header: @on_off
  }

  @presets [
    %{id: "docs", label: "Docs"},
    %{id: "dashboard", label: "Dashboard"},
    %{id: "marketing", label: "Marketing"},
    %{id: "inbox", label: "Inbox"}
  ]

  @preset_overrides %{
    "docs" => %{
      measure: "bleed",
      rails: "sidebar",
      sidebar_position: "start",
      sticky_header: "true"
    },
    "dashboard" => %{
      layout: "app",
      rails: "both",
      sidebar_position: "start",
      gap: "sm"
    },
    "marketing" => %{
      rails: "none",
      header: "false",
      external_bar: "true",
      measure: "inset-main",
      sticky_header: "true"
    },
    "inbox" => %{
      layout: "app",
      rails: "sidebar",
      sidebar_position: "end",
      collapse: "always"
    }
  }

  @preset_configs Map.new(@preset_overrides, fn {id, overrides} ->
                    {id, Map.merge(@defaults, overrides)}
                  end)

  def defaults, do: @defaults
  def fields, do: @field_keys
  def values(field), do: Map.get(@values, field)
  def presets, do: @presets

  def preset(id) when is_binary(id), do: Map.get(@preset_configs, id)
  def preset(_id), do: nil

  def valid_value?(field, value) when is_atom(field) and is_binary(value),
    do: value in Map.get(@values, field, [])

  def valid_value?(_field, _value), do: false

  @doc "The select options for a field, in display order."
  def options(field) do
    Enum.map(Map.get(@values, field, []), fn value ->
      %{value: value, label: Map.get(@labels, field, %{})[value] || value}
    end)
  end

  @doc """
  Builds a config from query params or stored settings.

  A `preset` param selects the base config; any other valid field params
  override it. Invalid values are ignored.
  """
  def from_params(params, base \\ nil) when is_map(params) do
    base = base || preset(params["preset"]) || @defaults

    Enum.reduce(@field_keys, base, fn field, acc ->
      value = Map.get(params, Atom.to_string(field))
      if valid_value?(field, value), do: Map.put(acc, field, value), else: acc
    end)
  end

  @doc """
  Encodes a config as query params.

  An exact preset match encodes as just `preset=<id>`; anything else encodes
  every field, so the URL always round-trips through `from_params/2`.
  """
  def to_params(config) do
    case Enum.find(@presets, fn %{id: id} -> @preset_configs[id] == config end) do
      nil -> Map.new(@field_keys, &{Atom.to_string(&1), Map.fetch!(config, &1)})
      %{id: id} -> %{"preset" => id}
    end
  end

  @doc """
  Maps a config to everything the preview renders.

  Returns the styled shell props, which slots are present, whether a
  full-width bar renders above the shell (which replaces the `:header` slot),
  the header props, and the utility classes the composition needs (the sticky
  slot wrapper, the mobile drawer toggle visibility, and the preview pane
  bound for the `app` layout).
  """
  def shell_props(config) do
    external_bar? = config.external_bar == "true"
    sidebar? = config.rails in ~w(sidebar both)
    aside? = config.rails in ~w(aside both)
    {container?, inset} = measure_props(config.measure)
    sticky? = config.sticky_header == "true"

    %{
      shell: %{
        layout: config.layout,
        sidebar_position: config.sidebar_position,
        sidebar_size: rail_size(config.sidebar_size),
        aside_size: rail_size(config.aside_size),
        gap: config.gap,
        surface: config.surface,
        sidebar_surface: config.sidebar_surface,
        aside_surface: config.aside_surface,
        inset: inset,
        dividers: config.dividers == "true",
        outline: config.outline == "true",
        collapse: config.collapse,
        container: container?
      },
      slots: %{
        banner?: config.banner == "true",
        # A full-width bar above the shell replaces the header slot; rendering
        # both would put two bars in the content column.
        header?: config.header == "true" and not external_bar?,
        sidebar?: sidebar?,
        aside?: aside?,
        footer?: config.footer == "true"
      },
      external_bar?: external_bar?,
      header: %{
        container: container?,
        sticky?: sticky?
      },
      # Inside a shell the `:header` slot is a plain wrapper, so the sticky
      # positioning goes on the slot and the header itself stays static.
      header_slot_class: if(sticky? and not external_bar?, do: "fl-sticky fl-top-0 fl-z-20"),
      # The mobile drawer toggle shows below the collapse breakpoint.
      toggle_class: toggle_class(config.collapse),
      # `app` fills the viewport, so the preview bounds it to its pane; `page`
      # grows with its content and lets the pane scroll.
      shell_class: if(config.layout == "app", do: "fl-flex-1 fl-min-h-0", else: "fl-flex-1")
    }
  end

  @doc "Renders the config as a copy-pasteable HEEx snippet (styled layer)."
  def snippet(config) do
    props = shell_props(config)

    []
    |> maybe_external_bar(props)
    |> Kernel.++(["<.shell id=\"app-shell\"#{shell_attrs(props)}>"])
    |> maybe_banner(props)
    |> maybe_header_slot(props)
    |> maybe_sidebar(props)
    |> maybe_aside(props)
    |> maybe_footer(props)
    |> Kernel.++(main_content())
    |> Kernel.++(["</.shell>"])
    |> Enum.join("\n")
  end

  # The three measures compose from `container` (shell + header pair) and
  # `inset`. Fluid leaves both off; bleed caps shell and header at one
  # measure; the restrained layouts panel the body or the main region.
  defp measure_props("bleed"), do: {true, "none"}
  defp measure_props("inset-body"), do: {false, "body"}
  defp measure_props("inset-main"), do: {false, "main"}
  defp measure_props(_fluid), do: {false, "none"}

  # Rail sizes accept a preset name, a pixel number, or any CSS length.
  defp rail_size(value) do
    case Integer.parse(value) do
      {pixels, ""} -> pixels
      _ -> value
    end
  end

  defp toggle_class("always"), do: nil
  defp toggle_class("never"), do: "fl-hidden"
  defp toggle_class(breakpoint), do: "#{breakpoint}:fl-hidden"

  defp shell_attrs(props) do
    shell = props.shell
    sidebar? = props.slots.sidebar?
    aside? = props.slots.aside?

    [
      attr("layout", shell.layout, "page"),
      attr("sidebar_position", shell.sidebar_position, "start", sidebar?),
      attr("sidebar_size", shell.sidebar_size, "md", sidebar?),
      attr("aside_size", shell.aside_size, "md", aside?),
      attr("gap", shell.gap, "none"),
      attr("surface", shell.surface, "solid"),
      attr("sidebar_surface", shell.sidebar_surface, "solid", sidebar?),
      attr("aside_surface", shell.aside_surface, "soft", aside?),
      attr("inset", shell.inset, "none"),
      attr("dividers", shell.dividers, true),
      attr("outline", shell.outline, true),
      attr("collapse", shell.collapse, "lg"),
      attr("container", shell.container, false)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join()
  end

  # One leading-space-prefixed attribute fragment, or nil when the value is
  # the styled default (or the region it belongs to is absent).
  defp attr(name, value, default, include? \\ true)
  defp attr(_name, value, default, _include?) when value == default, do: nil
  defp attr(_name, _value, _default, false), do: nil
  defp attr(name, true, _default, true), do: " #{name}"
  defp attr(name, false, _default, true), do: " #{name}={false}"
  defp attr(name, value, _default, true) when is_integer(value), do: " #{name}={#{value}}"
  defp attr(name, value, _default, true), do: " #{name}=\"#{value}\""

  defp maybe_external_bar(lines, props) do
    if props.external_bar? do
      sticky = attr("sticky", props.header.sticky?, true)
      container = attr("container", props.header.container, false)

      lines ++
        [
          "<.header id=\"app-bar\"#{sticky}#{container}>",
          "  <:brand>",
          "    <span class=\"fl-font-semibold\">Acme Inc</span>",
          "  </:brand>",
          "  <:actions>",
          "    <.button size=\"sm\" variant=\"surface\">Share</.button>",
          "  </:actions>",
          "</.header>",
          ""
        ]
    else
      lines
    end
  end

  defp maybe_banner(lines, props) do
    if props.slots.banner? do
      lines ++
        [
          "  <:banner>",
          "    <.alert intent=\"info\" title=\"Scheduled maintenance\">",
          "      The playground is read-only on Sunday.",
          "    </.alert>",
          "  </:banner>",
          ""
        ]
    else
      lines
    end
  end

  defp maybe_header_slot(lines, props) do
    if props.slots.header? do
      slot_class =
        case props.header_slot_class do
          nil -> ""
          class -> " class=\"#{class}\""
        end

      container = attr("container", props.header.container, false)

      brand =
        if props.slots.sidebar? do
          toggle_class =
            case props.toggle_class do
              nil -> ""
              class -> " class=\"#{class}\""
            end

          [
            "        <.button icon=\"fl-icon-menu\" aria-label=\"Open navigation\" square size=\"sm\"#{toggle_class} data-drawer-toggle=\"app-shell-sidebar\" />",
            "        <span class=\"fl-font-semibold\">Acme Inc</span>"
          ]
        else
          ["        <span class=\"fl-font-semibold\">Acme Inc</span>"]
        end

      lines ++
        [
          "  <:header#{slot_class}>",
          "    <.header sticky={false}#{container}>",
          "      <:brand>"
        ] ++
        brand ++
        [
          "      </:brand>",
          "      <:actions>",
          "        <.button size=\"sm\" variant=\"surface\">Share</.button>",
          "      </:actions>",
          "    </.header>",
          "  </:header>",
          ""
        ]
    else
      lines
    end
  end

  defp maybe_sidebar(lines, props) do
    if props.slots.sidebar? do
      lines ++
        [
          "  <:sidebar>",
          "    <.navlist label=\"Main\">",
          "      <.navlist_item active>Overview</.navlist_item>",
          "      <.navlist_item>Reports</.navlist_item>",
          "      <.navlist_item>Settings</.navlist_item>",
          "    </.navlist>",
          "  </:sidebar>",
          ""
        ]
    else
      lines
    end
  end

  defp maybe_aside(lines, props) do
    if props.slots.aside? do
      lines ++
        [
          "  <:aside>",
          "    <.stack gap=\"md\" class=\"fl-p-md\">",
          "      <.card>",
          "        <:title>Details</:title>",
          "        <:description>Supplementary content.</:description>",
          "      </.card>",
          "    </.stack>",
          "  </:aside>",
          ""
        ]
    else
      lines
    end
  end

  defp maybe_footer(lines, props) do
    if props.slots.footer? do
      lines ++
        [
          "  <:footer>",
          "    <.text size=\"sm\" color=\"muted\" class=\"fl-p-md\">© 2025 Acme Inc</.text>",
          "  </:footer>",
          ""
        ]
    else
      lines
    end
  end

  defp main_content do
    [
      "  <.page_header title=\"Overview\" description=\"A demo page inside the shell.\">",
      "    <:actions>",
      "      <.button size=\"sm\" variant=\"solid\" color=\"primary\">New report</.button>",
      "    </:actions>",
      "  </.page_header>",
      "",
      "  <.page_content>",
      "    <.card>",
      "      <:title>Welcome</:title>",
      "      <:description>Replace this content with your own.</:description>",
      "    </.card>",
      "  </.page_content>"
    ]
  end
end
