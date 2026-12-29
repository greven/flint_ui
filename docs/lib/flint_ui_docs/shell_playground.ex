defmodule FlintUIDocs.ShellPlayground do
  require EEx

  @moduledoc """
  Composition layer behind the shell playground.

  Maps a playground config (a flat map of string values, so it round-trips
  through query params) to the props of the styled `shell`, `header`, and the
  chrome around them, and renders the config back as a copy-pasteable HEEx
  snippet. Every row of the variation matrix must be expressible here with
  props alone; a row that cannot be expressed is a component gap.
  """

  # The config fields, in display and encoding order. Values are strings so a
  # config survives query params unchanged.
  @fields [
    theme: Enum.map(FlintUI.Theme.presets(), &Atom.to_string/1),
    scheme: ~w(system light dark),
    content: ~w(dashboard),
    layout: ~w(page app),
    measure: ~w(fluid bleed inset-body inset-main),
    rails: ~w(none sidebar aside both),
    sidebar_position: ~w(start end),
    sidebar_size: ~w(sm md lg 320 20rem),
    aside_size: ~w(sm md lg 320 20rem),
    sidebar_resizable: ~w(true false),
    aside_resizable: ~w(true false),
    sidebar_header: ~w(true false),
    sidebar_footer: ~w(true false),
    gap: ~w(none sm md lg),
    surface: ~w(solid soft strong transparent),
    sidebar_surface: ~w(solid soft strong transparent),
    aside_surface: ~w(solid soft strong transparent),
    header_surface: ~w(solid soft strong transparent),
    footer_surface: ~w(solid soft strong transparent),
    dividers: ~w(true false),
    outline: ~w(true false),
    collapse: ~w(always sm md lg xl 2xl never),
    collapse_mode: ~w(overlay push mini),
    navlist_size: ~w(sm md lg),
    navlist_rail: ~w(true false),
    navlist_icon_only: ~w(true false),
    banner: ~w(true false),
    header: ~w(off external internal),
    footer: ~w(off external internal),
    sticky_header: ~w(true false),
    split_bar: ~w(true false)
  ]

  @field_keys Keyword.keys(@fields)
  @values Map.new(@fields)

  @defaults %{
    theme: "default",
    scheme: "system",
    content: "dashboard",
    layout: "page",
    measure: "fluid",
    rails: "none",
    sidebar_position: "start",
    sidebar_size: "md",
    aside_size: "md",
    sidebar_resizable: "false",
    aside_resizable: "false",
    sidebar_header: "false",
    sidebar_footer: "false",
    gap: "none",
    surface: "transparent",
    sidebar_surface: "solid",
    aside_surface: "soft",
    header_surface: "solid",
    footer_surface: "solid",
    dividers: "true",
    outline: "true",
    collapse: "lg",
    collapse_mode: "overlay",
    navlist_size: "md",
    navlist_rail: "false",
    navlist_icon_only: "false",
    banner: "false",
    header: "internal",
    footer: "off",
    sticky_header: "false",
    split_bar: "false"
  }

  @on_off %{"true" => "On", "false" => "Off"}

  # Demo content per content type. Each entry provides the page header, the
  # sidebar nav items, the sidebar user card, the aside card, the footer text,
  # and the main region cards. Presets set `content` to swap the entire demo
  # scene.
  @content %{
    "dashboard" => %{
      page_title: "Dashboard",
      page_description: "A demo page inside the shell.",
      page_action: "New Order",
      page_action_icon: "lucide-plus",
      nav_label: "Main",
      nav_items: [
        %{label: "Overview", icon: "lucide-house", active: true},
        %{label: "Reports", icon: "lucide-chart-no-axes-column", active: false},
        %{label: "Settings", icon: "lucide-settings", active: false}
      ],
      aside_title: "Details",
      aside_description: "Supplementary content.",
      footer_text: "© 2025 Box Inc.",
      user_name: "John Doe",
      user_email: "john@example.com",
      user_initials: "JD",
      cards: [
        %{
          icon: "lucide-circle-euro",
          label: "Revenue",
          value: "€4,815",
          delta: "+4%",
          trend: :up
        },
        %{
          icon: "lucide-shopping-cart",
          label: "Orders",
          value: "1623",
          delta: "+8%",
          trend: :up
        },
        %{
          icon: "lucide-users",
          label: "Customers",
          value: "815",
          delta: "+23%",
          trend: :up
        },
        %{
          icon: "lucide-circle-dollar-sign-off",
          label: "Refunds",
          value: "16",
          delta: "-42%",
          trend: :down
        }
      ]
    }
  }

  # The surface ladder, shared by every region surface field.
  @surface_labels %{
    "solid" => "Solid",
    "soft" => "Soft",
    "strong" => "Strong",
    "transparent" => "Transparent"
  }

  # Rail size labels, shared by sidebar_size and aside_size.
  @size_labels %{
    "sm" => "SM",
    "md" => "MD",
    "lg" => "LG",
    "320" => "320 px",
    "20rem" => "20 rem"
  }

  # Scale labels (sm/md/lg only), shared by navlist_size.
  @scale_labels %{"sm" => "SM", "md" => "MD", "lg" => "LG"}

  # Mini rail toggle button attributes, pre-computed so the template line
  # stays short. All static — the button only renders in mini mode.
  @mini_toggle_attrs ~s| aria-label="Toggle mini rail" square size="sm" variant="ghost"| <>
                       ~s| phx-click={FlintUI.Base.toggle_shell_sidebar("app-shell")}| <>
                       ~s| data-shell-mini-toggle| <>
                       ~s| data-icon-collapsed="fl-icon-panel-open"| <>
                       ~s| data-icon-expanded="fl-icon-panel-close"|

  @labels %{
    scheme: %{"system" => "System", "light" => "Light", "dark" => "Dark"},
    content: %{"dashboard" => "Dashboard"},
    theme:
      Map.new(FlintUI.Theme.presets(), fn name ->
        label = name |> Atom.to_string() |> String.replace("_", " ") |> String.capitalize()
        {Atom.to_string(name), label}
      end),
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
      "both" => "Sidebar + Aside"
    },
    sidebar_position: %{"start" => "Start", "end" => "End"},
    sidebar_size: @size_labels,
    aside_size: @size_labels,
    sidebar_resizable: @on_off,
    aside_resizable: @on_off,
    sidebar_header: @on_off,
    sidebar_footer: @on_off,
    gap: %{"none" => "None", "sm" => "SM", "md" => "MD", "lg" => "LG"},
    surface: @surface_labels,
    sidebar_surface: @surface_labels,
    aside_surface: @surface_labels,
    header_surface: @surface_labels,
    footer_surface: @surface_labels,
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
    collapse_mode: %{"overlay" => "Overlay", "push" => "Push", "mini" => "Mini Rail"},
    navlist_size: @scale_labels,
    navlist_rail: @on_off,
    navlist_icon_only: @on_off,
    banner: @on_off,
    header: %{"off" => "Off", "external" => "External", "internal" => "Internal"},
    footer: %{"off" => "Off", "external" => "External", "internal" => "Internal"},
    sticky_header: @on_off,
    split_bar: @on_off
  }

  def defaults, do: @defaults
  def fields, do: @field_keys
  def values(field), do: Map.get(@values, field)

  @doc "The demo content for a content type, with trend badge colors resolved."
  def content(type) when is_binary(type) do
    case Map.get(@content, type) do
      nil ->
        content("dashboard")

      data ->
        cards =
          Enum.map(data.cards, fn card ->
            Map.put(card, :color, if(card.trend == :up, do: "success", else: "danger"))
          end)

        %{data | cards: cards}
    end
  end

  def content(_type), do: content("dashboard")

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
  The rail values present in a config: each rail is listed when the config
  names it alone or paired (`both`).
  """
  def rails_selection(%{rails: rails}) do
    Enum.filter(~w(sidebar aside), &(rails == &1 or rails == "both"))
  end

  @doc """
  The `rails` config value for a list of rail names.

  Unrecognized values map to `nil` so the caller rejects them.
  """
  def rails_from_selection(values) when is_list(values) do
    case values |> Enum.reject(&(&1 == "")) |> Enum.sort() do
      [] -> "none"
      ["aside"] -> "aside"
      ["sidebar"] -> "sidebar"
      ["aside", "sidebar"] -> "both"
      _ -> nil
    end
  end

  @doc """
  The `rails` config value with one rail enabled or disabled, keeping the
  other rail's state. The region section switches drive the rails through
  this instead of a checkbox group.
  """
  def set_rail(rails, rail, enabled) when rail in [:sidebar, :aside] and is_boolean(enabled) do
    name = Atom.to_string(rail)
    selection = rails_selection(%{rails: rails})

    selection =
      if enabled, do: Enum.uniq([name | selection]), else: List.delete(selection, name)

    rails_from_selection(selection)
  end

  @doc """
  The Internal/External options for a region's layout radio, internal first.
  The region's section switch owns the off state, so the radio only carries
  the two spawned layouts.
  """
  def region_layout_options do
    [%{value: "internal", label: "Internal"}, %{value: "external", label: "External"}]
  end

  @doc """
  Builds a config from query params.

  Valid field params override the defaults; invalid values and unknown keys
  are ignored.
  """
  def from_params(params) when is_map(params) do
    Enum.reduce(@field_keys, @defaults, fn field, acc ->
      value = Map.get(params, Atom.to_string(field))
      if valid_value?(field, value), do: Map.put(acc, field, value), else: acc
    end)
  end

  @doc """
  Encodes a config as query params.

  Only the fields that differ from the defaults are encoded, so the default
  config is a clean URL and every URL round-trips through `from_params/1`.
  """
  def to_params(config) do
    @field_keys
    |> Enum.reject(&(Map.fetch!(config, &1) == Map.fetch!(@defaults, &1)))
    |> Map.new(&{Atom.to_string(&1), Map.fetch!(config, &1)})
  end

  @doc """
  Maps a config to everything the preview renders.

  Returns the styled shell props, which slots are present, whether a
  full-width bar renders above the shell (which replaces the `:header` slot),
  the header props, and the utility classes the composition needs (the sticky
  slot wrapper, the mobile drawer toggle visibility, and the preview pane
  bound for the `app` layout).
  """
  # The preview header height, shared by the bar and — through the shell's
  # min-height rule — the pinned rail headers, so their hairlines align.
  @header_height "3.5rem"

  def shell_props(config) do
    external_bar? = config.header == "external"
    footer? = config.footer != "off"
    footer_external? = config.footer == "external"
    sidebar? = config.rails in ~w(sidebar both)
    aside? = config.rails in ~w(aside both)
    {container?, inset} = measure_props(config.measure)
    sticky? = config.sticky_header == "true"

    # The split bar needs a rail to host its cell and an internal header to
    # align with; the config value stays as set either way.
    split_bar? = config.split_bar == "true" and sidebar? and config.header == "internal"

    # The external bar and external footer both span the rails, so their inline
    # padding matches the rails' (--fl-shell-padding) instead of the gutter.
    rail_padding = fn condition ->
      if condition and (sidebar? or aside?),
        do: "var(--fl-shell-padding, var(--fl-spacing-lg))"
    end

    bar_padding_inline = rail_padding.(external_bar?)
    footer_padding_inline = rail_padding.(footer_external?)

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
        footer_surface: config.footer_surface,
        # Internal renders the footer in the content column between the rails;
        # external keeps it full-width below the body, mimicking the bar.
        footer_position: if(config.footer == "internal", do: "column", else: "full"),
        footer_padding_inline: footer_padding_inline,
        style: region_style("--fl-shell-footer-padding-inline", footer_padding_inline),
        inset: inset,
        dividers: config.dividers == "true",
        outline: config.outline == "true",
        collapse: config.collapse,
        collapse_mode: config.collapse_mode,
        sidebar_resizable: config.sidebar_resizable == "true",
        aside_resizable: config.aside_resizable == "true",
        container: container?
      },
      slots: %{
        # With an external bar the banner renders above the bar, outside the
        # shell; the slot covers the in-shell composition.
        banner?: config.banner == "true" and not external_bar?,
        # A full-width bar above the shell replaces the header slot; rendering
        # both would put two bars in the content column.
        header?: config.header == "internal",
        sidebar?: sidebar?,
        # The split bar owns the sidebar header slot while it is on, so the
        # brand row switch yields to it; the config value stays as set.
        sidebar_header?: sidebar? and config.sidebar_header == "true" and not split_bar?,
        sidebar_footer?: sidebar? and config.sidebar_footer == "true",
        aside?: aside?,
        footer?: footer?
      },
      external_bar?: external_bar?,
      split_bar?: split_bar?,
      split_bar_cell_class: split_bar_cell_class(config),
      # The banner stays the topmost chrome: with an external bar it renders
      # above the bar instead of inside the shell.
      banner_above?: external_bar? and config.banner == "true",
      header: %{
        container: container?,
        sticky?: sticky?,
        surface: config.header_surface,
        bar_padding_inline: bar_padding_inline,
        style: region_style("--fl-header-padding-inline", bar_padding_inline)
      },
      # Inside a shell the `:header` slot is a plain wrapper, so the sticky
      # positioning goes on the slot and the header itself stays static.
      header_slot_class:
        if(sticky? and not external_bar? and config.header == "internal",
          do: "fl-sticky fl-top-0 fl-z-20"
        ),
      # The mobile drawer toggle shows below the collapse breakpoint — except
      # in mini mode, where the collapsed rail stays in flow and needs no toggle.
      toggle_class: toggle_class(config),
      # Navlist content props: the sidebar rail's own appearance, independent
      # of the shell's collapse behavior.
      navlist: %{
        size: config.navlist_size,
        rail: config.navlist_rail == "true",
        icon_only: config.navlist_icon_only == "true"
      },
      # `app` fills the viewport, so the preview bounds it to its pane; `page`
      # grows with its content and lets the pane scroll.
      shell_class: if(config.layout == "app", do: "fl-flex-1 fl-min-h-0", else: "fl-flex-1")
    }
  end

  # The shell root style carries the fixed preview header height plus an
  # optional region padding override; the external bar carries the same height
  # since it renders outside the shell root. The padding CSS var name differs
  # per region.
  defp region_style(padding_var, padding_value) do
    join_style([
      "--fl-header-height: #{@header_height}",
      padding_value && "#{padding_var}: #{padding_value}"
    ])
  end

  defp join_style(decls), do: decls |> Enum.reject(&is_nil/1) |> Enum.join("; ")

  # The cell's bottom hairline continues the header bar's border across the
  # rail. Its color follows the header surface so the line stays continuous,
  # and the Outline switch clears it like the bar's own border. The cell's
  # height is not fixed here: the shell's min-height rule matches the bar,
  # and the borderless case clears the shell's own header hairline
  # explicitly with fl-border-b-0.
  defp split_bar_cell_class(config) do
    if config.outline == "true" do
      color =
        case config.header_surface do
          "soft" -> "fl-border-subtle"
          "strong" -> "fl-border-strong"
          _ -> "fl-border-default"
        end

      "fl-border-b #{color}"
    else
      "fl-border-b-0"
    end
  end

  # Prop fields whose preset values encode booleans as strings.
  @boolean_props [:button_depth, :button_uppercase, :card_depth]

  @doc """
  The active theme preset's component props. Demo components that omit a prop
  receive these, mirroring `config :flint_ui, defaults: ...` in a consumer app
  (`mix flint.preset.import`); explicit props still win. Component props have
  no CSS representation, so a runtime `data-theme` attribute alone never
  applies them.
  """
  def theme_props(config) do
    settings = Map.merge(FlintUI.Preset.defaults(), FlintUI.Theme.settings_for(config.theme))

    Map.new(FlintUI.Preset.prop_fields(), fn field ->
      value = Map.fetch!(settings, field)
      {field, if(field in @boolean_props, do: value == "true", else: value)}
    end)
  end

  @doc "Renders the config as a copy-pasteable HEEx snippet (styled layer)."
  def snippet(config, flavor \\ :flint)

  def snippet(config, flavor) do
    props = shell_props(config)
    demo = content(config.content)

    snippet =
      render_snippet(
        props: props,
        demo: demo,
        shell_attrs: shell_attrs(props),
        navlist_attrs: navlist_attrs(props),
        external_bar_attrs: external_bar_attrs(props),
        header_attrs: header_attrs(props),
        header_slot_class_attr: class_attr(props.header_slot_class),
        toggle_class_attr: class_attr(props.toggle_class),
        bar_style_attr: bar_style(props.header.bar_padding_inline),
        drawer_toggle_attrs: drawer_toggle_attrs(props),
        mini_toggle_attrs: @mini_toggle_attrs
      )

    if flavor == :tailwind,
      do: FlintUIDocs.SnippetUtilities.to_tailwind(snippet),
      else: snippet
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

  # Literal strings per breakpoint: the JIT scans sources for class tokens, so
  # an interpolated "#{breakpoint}:fl-hidden" would never be generated unless
  # the literal happened to appear elsewhere.
  defp toggle_class(%{collapse_mode: "mini"}), do: "fl-hidden"
  defp toggle_class(%{collapse: collapse}), do: breakpoint_toggle_class(collapse)

  defp breakpoint_toggle_class("always"), do: nil
  defp breakpoint_toggle_class("never"), do: "fl-hidden"
  defp breakpoint_toggle_class("sm"), do: "sm:fl-hidden"
  defp breakpoint_toggle_class("md"), do: "md:fl-hidden"
  defp breakpoint_toggle_class("lg"), do: "lg:fl-hidden"
  defp breakpoint_toggle_class("xl"), do: "xl:fl-hidden"
  defp breakpoint_toggle_class("2xl"), do: "2xl:fl-hidden"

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
      attr("footer_surface", shell.footer_surface, "solid", props.slots.footer?),
      attr("footer_position", shell.footer_position, "full", props.slots.footer?),
      attr("inset", shell.inset, "none"),
      attr("dividers", shell.dividers, true),
      attr("outline", shell.outline, true),
      attr("collapse", shell.collapse, "lg"),
      attr("collapse_mode", shell.collapse_mode, "overlay", sidebar?),
      attr("sidebar_resizable", shell.sidebar_resizable, false, sidebar?),
      attr("aside_resizable", shell.aside_resizable, false, aside?),
      attr("container", shell.container, false),
      footer_style(props)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join()
  end

  # With an external bar the footer mimics the bar's inline padding.
  defp footer_style(props) do
    if props.slots.footer? && props.shell.footer_padding_inline do
      " style=\"--fl-shell-footer-padding-inline: #{props.shell.footer_padding_inline}\""
    end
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

  # The bar spans the rails, so its inline padding matches theirs on both sides.
  defp bar_style(nil), do: ""
  defp bar_style(value), do: " style=\"--fl-header-padding-inline: #{value}\""

  # A class attribute fragment, or empty string when there is no class.
  defp class_attr(nil), do: ""
  defp class_attr(class), do: " class=\"#{class}\""

  # Navlist content props as an attribute string.
  defp navlist_attrs(props) do
    [
      attr("size", props.navlist.size, "md"),
      attr("rail", props.navlist.rail, false),
      attr("icon_only", props.navlist.icon_only, false)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join()
  end

  # External bar attributes: sticky, container, surface, and inline padding.
  defp external_bar_attrs(props) do
    [
      attr("sticky", props.header.sticky?, true),
      attr("container", props.header.container, false),
      attr("surface", props.header.surface, "solid"),
      bar_style(props.header.bar_padding_inline)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join()
  end

  # Internal header attributes: container and surface.
  defp header_attrs(props) do
    [
      attr("container", props.header.container, false),
      attr("surface", props.header.surface, "solid")
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join()
  end

  # Drawer toggle button attributes, pre-computed so the template line stays
  # short. The toggle class is dynamic (breakpoint-dependent).
  defp drawer_toggle_attrs(props) do
    [
      ~s( aria-label="Open navigation"),
      " square",
      ~s( size="sm"),
      ~s( variant="ghost"),
      class_attr(props.toggle_class),
      ~s( data-drawer-toggle="app-shell-sidebar")
    ]
    |> Enum.join()
  end

  # The snippet template. Compiled into `render_snippet/1` at compile time;
  # the `<%= if %>` / `<% end %>` pairs sit on content lines so conditionals
  # emit no stray blank lines. Section separators are explicit blank lines.
  @snippet_template """
  <%= if @props.external_bar? do %><%= if @props.banner_above? do %><.alert intent="info" title="Scheduled maintenance">
    The playground is read-only on Sunday.
  </.alert>

  <% end %><.header id="app-bar"<%= @external_bar_attrs %>>
    <:brand>
      <span class="fl-font-semibold">Box Inc.</span>
    </:brand>
    <:actions>
      <.button size="sm" variant="surface">Share</.button>
    </:actions>
  </.header>

  <% end %><.shell id="app-shell"<%= @shell_attrs %>>
  <%= if @props.slots.banner? do %>  <:banner>
      <.alert intent="info" title="Scheduled maintenance">
        The playground is read-only on Sunday.
      </.alert>
    </:banner>

  <% end %><%= if @props.slots.header? do %>  <:header<%= @header_slot_class_attr %>>
      <.header sticky={false}<%= @header_attrs %>>
        <:brand>
  <%= if @props.slots.sidebar? do %>          <.button<%= @drawer_toggle_attrs %>>
            <.menu_mark class="fl-text-muted" />
          </.button>
  <%= if @props.shell.collapse_mode == "mini" do %>          <.button<%= @mini_toggle_attrs %>>
            <.icon name="fl-icon-panel-close" data-shell-mini-icon />
          </.button>
  <% end %><% end %>          <span class="fl-font-semibold">Box Inc.</span>
        </:brand>
        <:actions>
          <.button size="sm" variant="surface">Share</.button>
        </:actions>
      </.header>
    </:header>

  <% end %><%= if @props.slots.sidebar_header? do %>  <:sidebar_header>
    <span class="fl-font-semibold">Box Inc.</span>
  </:sidebar_header>

  <% end %><%= if @props.slots.sidebar? do %>  <:sidebar>
      <.navlist label="<%= @demo.nav_label %>"<%= @navlist_attrs %>>
  <%= for item <- @demo.nav_items do %>        <.navlist_item icon="<%= item.icon %>"<%= if item.active,
       do: " active" %> aria-label="<%= item.label %>">
          <%= item.label %>
        </.navlist_item>
  <% end %>      </.navlist>
    </:sidebar>

  <% end %><%= if @props.slots.sidebar_footer? do %>  <:sidebar_footer>
    <.text size="sm" color="muted"><%= @demo.user_name %></.text>
  </:sidebar_footer>

  <% end %><%= if @props.slots.aside? do %>  <:aside>
      <.stack gap="md" class="fl-p-md">
        <.card>
          <:title><%= @demo.aside_title %></:title>
          <:description><%= @demo.aside_description %></:description>
        </.card>
      </.stack>
    </:aside>

  <% end %><%= if @props.slots.footer? do %>  <:footer>
      <.text size="sm" color="muted" class="fl-p-md"><%= @demo.footer_text %></.text>
    </:footer>

  <% end %>  <.page_header title="<%= @demo.page_title %>" description="<%= @demo.page_description %>">
      <:actions>
        <.button size="sm" variant="solid" color="primary"><%= @demo.page_action %></.button>
      </:actions>
    </.page_header>

    <.page_content>
      <div class="fl-grid">
  <%= for card <- @demo.cards do %>        <.card>
          <div class="fl-stack fl-gap-md">
            <.icon name="<%= card.icon %>" variant="soft" shape="circle" color="success" size="lg" />
            <div class="fl-stack fl-gap-xs">
              <span class="fl-text-xs fl-font-medium fl-text-muted fl-uppercase"><%= card.label %></span>
              <div class="fl-cluster fl-items-center fl-gap-sm">
                <span class="fl-text-2xl fl-font-bold"><%= card.value %></span>
                <.badge color="<%= card.color %>" size="sm" pill><%= card.delta %></.badge>
              </div>
            </div>
          </div>
        </.card>
  <% end %>      </div>
    </.page_content>
  </.shell>
  """

  EEx.function_from_string(:defp, :render_snippet, @snippet_template, [:assigns])
end
