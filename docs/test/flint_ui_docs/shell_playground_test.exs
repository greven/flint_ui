defmodule FlintUIDocs.ShellPlaygroundTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.ShellPlayground

  describe "defaults and fields" do
    test "every field has a default within its values" do
      for field <- ShellPlayground.fields() do
        assert ShellPlayground.valid_value?(field, Map.fetch!(ShellPlayground.defaults(), field))
      end
    end

    test "options cover every value with a label" do
      for field <- ShellPlayground.fields() do
        options = ShellPlayground.options(field)
        assert Enum.map(options, & &1.value) == ShellPlayground.values(field)

        for option <- options do
          assert is_binary(option.label) and option.label != ""
        end
      end
    end

    test "on/off fields always list On before Off, regardless of the default" do
      on_off =
        Enum.filter(ShellPlayground.fields(), fn field ->
          ShellPlayground.values(field) |> Enum.sort() == ~w(false true)
        end)

      assert on_off != []

      for field <- on_off do
        assert ShellPlayground.values(field) == ~w(true false)
      end
    end

    test "rejects invalid values" do
      refute ShellPlayground.valid_value?(:layout, "grid")
      refute ShellPlayground.valid_value?(:layout, nil)
      refute ShellPlayground.valid_value?(:unknown, "page")
    end
  end

  describe "from_params and to_params" do
    test "round-trips the defaults through a clean param set" do
      config = ShellPlayground.defaults()
      assert ShellPlayground.to_params(config) == %{}
      assert config |> ShellPlayground.to_params() |> ShellPlayground.from_params() == config
    end

    test "encodes only the fields that differ from the defaults" do
      config = %{ShellPlayground.defaults() | layout: "app", gap: "lg", footer: "internal"}
      params = ShellPlayground.to_params(config)

      assert params == %{"layout" => "app", "gap" => "lg", "footer" => "internal"}
      assert ShellPlayground.from_params(params) == config
    end

    test "applies field params over the defaults" do
      config = ShellPlayground.from_params(%{"gap" => "lg", "collapse" => "never"})

      assert config.gap == "lg"
      assert config.collapse == "never"
      assert config.layout == "page"
    end

    test "ignores invalid values and unknown keys" do
      assert ShellPlayground.from_params(%{"preset" => "nope", "layout" => "grid"}) ==
               ShellPlayground.defaults()

      assert ShellPlayground.from_params(%{"layout" => "app", "gap" => "huge"}) ==
               %{ShellPlayground.defaults() | layout: "app"}

      # Old boolean chrome params no longer decode.
      assert ShellPlayground.from_params(%{"header" => "true", "external_bar" => "true"}).header ==
               "internal"

      assert ShellPlayground.from_params(%{"footer" => "true"}).footer == "off"
    end

    test "round-trips the preview theme and scheme params" do
      config = ShellPlayground.from_params(%{"theme" => "mono", "scheme" => "dark"})

      assert config.theme == "mono"
      assert config.scheme == "dark"
      assert ShellPlayground.to_params(config) == %{"theme" => "mono", "scheme" => "dark"}
      assert ShellPlayground.from_params(%{"theme" => "nope"}).theme == "default"
      assert ShellPlayground.from_params(%{"scheme" => "nope"}).scheme == "system"
    end
  end

  describe "rails selection" do
    test "rails_selection maps each config state to the checked values" do
      assert ShellPlayground.rails_selection(%{rails: "none"}) == []
      assert ShellPlayground.rails_selection(%{rails: "sidebar"}) == ["sidebar"]
      assert ShellPlayground.rails_selection(%{rails: "aside"}) == ["aside"]
      assert ShellPlayground.rails_selection(%{rails: "both"}) == ["sidebar", "aside"]
    end

    test "rails_from_selection maps a submission back to the config value" do
      assert ShellPlayground.rails_from_selection([""]) == "none"
      assert ShellPlayground.rails_from_selection(["", "sidebar"]) == "sidebar"
      assert ShellPlayground.rails_from_selection(["aside"]) == "aside"
      assert ShellPlayground.rails_from_selection(["sidebar", "", "aside"]) == "both"
      assert ShellPlayground.rails_from_selection(["bogus"]) == nil
    end

    test "the two mappings round-trip every rails state" do
      for rails <- ~w(none sidebar aside both) do
        selection = ShellPlayground.rails_selection(%{rails: rails})
        assert ShellPlayground.rails_from_selection(selection) == rails
        assert ShellPlayground.rails_from_selection(["" | selection]) == rails
      end
    end

    test "set_rail toggles one rail and keeps the other" do
      assert ShellPlayground.set_rail("none", :sidebar, true) == "sidebar"
      assert ShellPlayground.set_rail("none", :aside, true) == "aside"
      assert ShellPlayground.set_rail("sidebar", :aside, true) == "both"
      assert ShellPlayground.set_rail("aside", :sidebar, true) == "both"
      assert ShellPlayground.set_rail("both", :sidebar, false) == "aside"
      assert ShellPlayground.set_rail("both", :aside, false) == "sidebar"
      assert ShellPlayground.set_rail("sidebar", :sidebar, false) == "none"
      assert ShellPlayground.set_rail("aside", :aside, false) == "none"

      # Re-applying the current state is stable.
      assert ShellPlayground.set_rail("both", :sidebar, true) == "both"
      assert ShellPlayground.set_rail("none", :aside, false) == "none"
    end
  end

  describe "region_layout_options/0" do
    test "carries the two spawned layouts, internal first, without the off state" do
      assert ShellPlayground.region_layout_options() == [
               %{value: "internal", label: "Internal"},
               %{value: "external", label: "External"}
             ]
    end
  end

  describe "shell_props/1 — the variation matrix" do
    test "layout maps to the shell layout prop" do
      for layout <- ~w(page app) do
        props = ShellPlayground.shell_props(%{ShellPlayground.defaults() | layout: layout})
        assert props.shell.layout == layout
      end
    end

    test "measure maps to container and inset" do
      fluid = ShellPlayground.shell_props(ShellPlayground.defaults())
      assert fluid.shell.container == false
      assert fluid.shell.inset == "none"
      assert fluid.header.container == false

      bleed =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | measure: "bleed"})

      assert bleed.shell.container == true
      assert bleed.shell.inset == "none"
      # The header pairs with the shell so bar and content share one measure.
      assert bleed.header.container == true

      body =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | measure: "inset-body"})

      assert body.shell.inset == "body"
      assert body.shell.container == false

      main =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | measure: "inset-main"})

      assert main.shell.inset == "main"
    end

    test "rails map to sidebar and aside slots" do
      none = ShellPlayground.shell_props(ShellPlayground.defaults())
      refute none.slots.sidebar?
      refute none.slots.aside?

      sidebar =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | rails: "sidebar"})

      assert sidebar.slots.sidebar?
      refute sidebar.slots.aside?

      aside = ShellPlayground.shell_props(%{ShellPlayground.defaults() | rails: "aside"})
      refute aside.slots.sidebar?
      assert aside.slots.aside?

      both = ShellPlayground.shell_props(%{ShellPlayground.defaults() | rails: "both"})
      assert both.slots.sidebar?
      assert both.slots.aside?
    end

    test "sidebar position reaches the shell prop" do
      for position <- ~w(start end) do
        props =
          ShellPlayground.shell_props(%{
            ShellPlayground.defaults()
            | rails: "both",
              sidebar_position: position
          })

        assert props.shell.sidebar_position == position
      end
    end

    test "collapse mode reaches the shell prop" do
      base = %{ShellPlayground.defaults() | rails: "sidebar"}

      assert ShellPlayground.shell_props(base).shell.collapse_mode == "overlay"

      assert ShellPlayground.shell_props(%{base | collapse_mode: "push"}).shell.collapse_mode ==
               "push"

      assert ShellPlayground.shell_props(%{base | collapse_mode: "mini"}).shell.collapse_mode ==
               "mini"
    end

    test "split bar gates on a rail and an internal header" do
      base = ShellPlayground.defaults()

      # The preview header height is constant across configurations, on the
      # shell root and the external bar alike.
      default_props = ShellPlayground.shell_props(base)
      assert default_props.shell.style =~ "--fl-header-height: 3.5rem"
      assert default_props.header.style =~ "--fl-header-height: 3.5rem"

      refute default_props.split_bar?

      on = %{base | split_bar: "true"}
      refute ShellPlayground.shell_props(on).split_bar?

      with_rail = %{on | rails: "sidebar"}
      props = ShellPlayground.shell_props(with_rail)
      assert props.split_bar?
      assert props.split_bar_cell_class == "fl-border-b fl-border-default"

      # The cell hairline follows the header surface and the Outline switch;
      # without an outline it clears the shell's own header divider so the
      # line stays continuous with the borderless bar.
      assert ShellPlayground.shell_props(%{with_rail | header_surface: "soft"}).split_bar_cell_class =~
               "fl-border-subtle"

      assert ShellPlayground.shell_props(%{with_rail | outline: "false"}).split_bar_cell_class ==
               "fl-border-b-0"

      refute ShellPlayground.shell_props(%{with_rail | header: "external"}).split_bar?
      refute ShellPlayground.shell_props(%{with_rail | header: "off"}).split_bar?
    end

    test "sidebar header and footer slots gate on the rail and the split bar" do
      base = ShellPlayground.defaults()

      refute ShellPlayground.shell_props(base).slots.sidebar_header?
      refute ShellPlayground.shell_props(base).slots.sidebar_footer?

      on = %{base | rails: "sidebar", sidebar_header: "true", sidebar_footer: "true"}
      props = ShellPlayground.shell_props(on)
      assert props.slots.sidebar_header?
      assert props.slots.sidebar_footer?

      # No rail, no regions, whatever the switches say.
      refute ShellPlayground.shell_props(%{on | rails: "none"}).slots.sidebar_header?
      refute ShellPlayground.shell_props(%{on | rails: "aside"}).slots.sidebar_footer?

      # The split bar owns the header slot while it is on; the footer is
      # independent.
      split = %{on | split_bar: "true"}
      refute ShellPlayground.shell_props(split).slots.sidebar_header?
      assert ShellPlayground.shell_props(split).slots.sidebar_footer?
    end

    test "rail sizes accept presets, pixel numbers, and CSS lengths" do
      base = %{ShellPlayground.defaults() | rails: "both"}

      assert ShellPlayground.shell_props(%{base | sidebar_size: "sm"}).shell.sidebar_size == "sm"
      assert ShellPlayground.shell_props(%{base | sidebar_size: "320"}).shell.sidebar_size == 320

      assert ShellPlayground.shell_props(%{base | sidebar_size: "20rem"}).shell.sidebar_size ==
               "20rem"

      assert ShellPlayground.shell_props(%{base | aside_size: "lg"}).shell.aside_size == "lg"
      assert ShellPlayground.shell_props(%{base | aside_size: "320"}).shell.aside_size == 320
    end

    test "rail interaction fields reach the shell props" do
      default = ShellPlayground.shell_props(ShellPlayground.defaults())
      refute default.shell.sidebar_resizable
      refute default.shell.aside_resizable

      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | sidebar_resizable: "true",
            aside_resizable: "true"
        })

      assert props.shell.sidebar_resizable
      assert props.shell.aside_resizable
    end

    test "navlist props reach the props map" do
      default = ShellPlayground.shell_props(ShellPlayground.defaults())
      assert default.navlist.size == "md"
      refute default.navlist.rail
      refute default.navlist.icon_only

      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | navlist_size: "lg",
            navlist_rail: "true",
            navlist_icon_only: "true"
        })

      assert props.navlist.size == "lg"
      assert props.navlist.rail
      assert props.navlist.icon_only
    end

    test "gap, surfaces, dividers, outline, and collapse map to shell props" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | gap: "lg",
            surface: "soft",
            sidebar_surface: "soft",
            aside_surface: "strong",
            header_surface: "strong",
            footer_surface: "soft",
            dividers: "false",
            outline: "false",
            collapse: "xl"
        })

      assert props.shell.gap == "lg"
      assert props.shell.surface == "soft"
      assert props.shell.sidebar_surface == "soft"
      assert props.shell.aside_surface == "strong"
      assert props.shell.footer_surface == "soft"
      assert props.header.surface == "strong"
      assert props.shell.dividers == false
      assert props.shell.outline == false
      assert props.shell.collapse == "xl"
    end

    test "every collapse value is expressible" do
      for collapse <- ShellPlayground.values(:collapse) do
        props =
          ShellPlayground.shell_props(%{ShellPlayground.defaults() | collapse: collapse})

        assert props.shell.collapse == collapse
      end
    end

    test "chrome settings map to slots" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | banner: "true",
            footer: "internal",
            header: "off"
        })

      assert props.slots.banner?
      assert props.slots.footer?
      refute props.slots.header?
      refute props.external_bar?
    end

    test "header external renders the bar above the shell and omits the slot" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | header: "external"
        })

      assert props.external_bar?
      refute props.slots.header?
    end

    test "an external bar hoists the banner above it" do
      hoisted =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | header: "external",
            banner: "true"
        })

      assert hoisted.banner_above?
      refute hoisted.slots.banner?

      # Without the bar the banner stays in the shell slot.
      in_shell = ShellPlayground.shell_props(%{ShellPlayground.defaults() | banner: "true"})
      refute in_shell.banner_above?
      assert in_shell.slots.banner?

      # No banner, no hoist.
      bare =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | header: "external"})

      refute bare.banner_above?
    end

    test "the external bar matches the rail inline padding only when rails are present" do
      with_rails =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | header: "external",
            rails: "both"
        })

      assert with_rails.header.bar_padding_inline ==
               "var(--fl-shell-padding, var(--fl-spacing-lg))"

      without_rails =
        ShellPlayground.shell_props(%{ShellPlayground.defaults() | header: "external"})

      assert without_rails.header.bar_padding_inline == nil

      # The in-column header keeps the content gutter.
      in_column = ShellPlayground.shell_props(%{ShellPlayground.defaults() | rails: "both"})
      assert in_column.header.bar_padding_inline == nil
    end

    test "the footer's own setting drives its position, independent of the header" do
      # Footer external stays full-width below the body and mirrors the bar's
      # padding when rails are present.
      external =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | footer: "external",
            rails: "both"
        })

      assert external.shell.footer_position == "full"

      assert external.shell.footer_padding_inline ==
               "var(--fl-shell-padding, var(--fl-spacing-lg))"

      # Without rails the gutter needs no override.
      without_rails =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | footer: "external"
        })

      assert without_rails.shell.footer_position == "full"
      assert without_rails.shell.footer_padding_inline == nil

      # Footer internal renders in the content column with the plain gutter.
      internal =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | footer: "internal",
            rails: "both"
        })

      assert internal.shell.footer_position == "column"
      assert internal.shell.footer_padding_inline == nil
      assert internal.slots.footer?

      # Footer off renders no footer.
      off = ShellPlayground.shell_props(%{ShellPlayground.defaults() | footer: "off"})
      refute off.slots.footer?

      # The footer never follows the header: an external header with an
      # internal footer still renders in the column...
      external_header =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | header: "external",
            footer: "internal",
            rails: "sidebar"
        })

      assert external_header.shell.footer_position == "column"
      assert external_header.shell.footer_padding_inline == nil

      # ...and an internal header with an external footer still mimics the bar.
      internal_header =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | header: "internal",
            footer: "external",
            rails: "sidebar"
        })

      assert internal_header.shell.footer_position == "full"

      assert internal_header.shell.footer_padding_inline ==
               "var(--fl-shell-padding, var(--fl-spacing-lg))"
    end

    test "a sticky header puts the sticky utilities on the slot wrapper" do
      sticky =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            sticky_header: "true"
        })

      assert sticky.header_slot_class == "fl-sticky fl-top-0 fl-z-20"
      assert sticky.header.sticky?

      static = ShellPlayground.shell_props(ShellPlayground.defaults())
      assert static.header_slot_class == nil
      refute static.header.sticky?
    end

    test "the mobile toggle visibility follows the collapse breakpoint" do
      base = %{ShellPlayground.defaults() | rails: "sidebar"}

      assert ShellPlayground.shell_props(%{base | collapse: "always"}).toggle_class == nil
      assert ShellPlayground.shell_props(%{base | collapse: "never"}).toggle_class == "fl-hidden"
      assert ShellPlayground.shell_props(%{base | collapse: "md"}).toggle_class == "md:fl-hidden"

      assert ShellPlayground.shell_props(%{base | collapse: "2xl"}).toggle_class ==
               "2xl:fl-hidden"

      # Mini mode keeps the collapsed rail in flow, so the drawer toggle never shows.
      assert ShellPlayground.shell_props(%{base | collapse_mode: "mini"}).toggle_class ==
               "fl-hidden"
    end

    test "the app layout is bounded to the preview pane" do
      assert ShellPlayground.shell_props(%{ShellPlayground.defaults() | layout: "app"}).shell_class ==
               "fl-flex-1 fl-min-h-0"

      assert ShellPlayground.shell_props(ShellPlayground.defaults()).shell_class == "fl-flex-1"
    end
  end

  describe "theme_props/1" do
    test "the default theme yields the preset defaults" do
      props = ShellPlayground.theme_props(ShellPlayground.defaults())

      assert props.card_variant == "solid"
      assert props.card_depth == true
      assert props.button_variant == "surface"
      assert props.button_depth == true
      assert props.button_uppercase == false
    end

    test "a preset's component props apply, with booleans decoded" do
      paper = ShellPlayground.theme_props(%{ShellPlayground.defaults() | theme: "paper"})
      assert paper.card_variant == "soft"

      modern = ShellPlayground.theme_props(%{ShellPlayground.defaults() | theme: "modern"})
      assert modern.button_variant == "solid"
      assert modern.button_uppercase == true
      assert modern.button_depth == false
      assert modern.card_depth == false
    end

    test "fields a preset does not mention fall back to the defaults" do
      tide = ShellPlayground.theme_props(%{ShellPlayground.defaults() | theme: "tide"})
      assert tide.card_variant == "solid"
      assert tide.button_variant == "surface"
    end
  end

  describe "snippet/1" do
    test "renders only props that differ from the styled defaults" do
      snippet = ShellPlayground.snippet(ShellPlayground.defaults())

      # The playground default surface is transparent, unlike the styled default.
      assert snippet =~ ~s(<.shell id="app-shell" surface="transparent">)
      refute snippet =~ "layout="
      refute snippet =~ "gap="
      refute snippet =~ "collapse="
    end

    test "ignores the preview theme and scheme" do
      themed =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | theme: "mono",
            scheme: "dark",
            layout: "app"
        })

      plain = ShellPlayground.snippet(%{ShellPlayground.defaults() | layout: "app"})

      assert themed == plain
    end

    test "renders changed props with their HEEx value syntax" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | layout: "app",
            rails: "both",
            sidebar_position: "end",
            sidebar_size: "320",
            aside_size: "20rem",
            gap: "sm",
            measure: "bleed",
            dividers: "false",
            collapse: "always"
        })

      assert snippet =~ ~s(layout="app")
      assert snippet =~ ~s(sidebar_position="end")
      assert snippet =~ ~s(sidebar_size={320})
      assert snippet =~ ~s(aside_size="20rem")
      assert snippet =~ ~s(gap="sm")
      assert snippet =~ " container"
      assert snippet =~ "dividers={false}"
      assert snippet =~ ~s(collapse="always")
      refute snippet =~ "collapse_mode="
    end

    test "renders the push collapse mode with the sidebar" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            collapse_mode: "push"
        })

      assert snippet =~ ~s(collapse_mode="push")

      # Without a sidebar the mode is meaningless and stays out of the snippet.
      refute ShellPlayground.snippet(%{ShellPlayground.defaults() | collapse_mode: "push"}) =~
               "collapse_mode="
    end

    test "renders the mini collapse mode with the sidebar" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            collapse_mode: "mini"
        })

      assert snippet =~ ~s(collapse_mode="mini")

      # Mini mode emits the client-side mini rail toggle in the header brand.
      assert snippet =~ ~s(aria-label="Toggle mini rail")
      assert snippet =~ "data-shell-mini-toggle"
      assert snippet =~ ~s|phx-click={FlintUI.Base.toggle_shell_sidebar("app-shell")}|
      assert snippet =~ ~s(data-icon-collapsed="fl-icon-panel-open")
      assert snippet =~ ~s(data-icon-expanded="fl-icon-panel-close")
      assert snippet =~ ~s(<.icon name="fl-icon-panel-close" data-shell-mini-icon />)

      # Both sidebar toggle buttons are always ghost variant.
      assert snippet =~ ~s(aria-label="Toggle mini rail" square size="sm" variant="ghost")
      assert snippet =~ ~s(aria-label="Open navigation" square size="sm" variant="ghost")

      # Other modes keep the drawer toggle only.
      refute ShellPlayground.snippet(%{
               ShellPlayground.defaults()
               | rails: "sidebar",
                 collapse_mode: "overlay"
             }) =~ "Toggle mini rail"
    end

    test "renders the sidebar header and footer slots when enabled" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            sidebar_header: "true",
            sidebar_footer: "true"
        })

      assert snippet =~ "<:sidebar_header>"
      assert snippet =~ "<:sidebar_footer>"
      assert snippet =~ "John Doe"

      # Off by default, and gated on the rail like every sidebar prop.
      plain = ShellPlayground.snippet(%{ShellPlayground.defaults() | rails: "sidebar"})
      refute plain =~ "<:sidebar_header>"
      refute plain =~ "<:sidebar_footer>"

      refute ShellPlayground.snippet(%{
               ShellPlayground.defaults()
               | sidebar_header: "true",
                 sidebar_footer: "true"
             }) =~ "<:sidebar_header>"
    end

    test "omits rail props when the rails are absent" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | sidebar_size: "sm",
            aside_size: "lg",
            sidebar_position: "end"
        })

      refute snippet =~ "sidebar_size"
      refute snippet =~ "aside_size"
      refute snippet =~ "sidebar_position"
      refute snippet =~ "<:sidebar>"
      refute snippet =~ "<:aside>"
    end

    test "renders the header slot with the drawer toggle when a sidebar is present" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            sticky_header: "true"
        })

      assert snippet =~ ~s(<:header class="fl-sticky fl-top-0 fl-z-20">)
      assert snippet =~ "sticky={false}"
      assert snippet =~ ~s(data-drawer-toggle="app-shell-sidebar")
      assert snippet =~ ~s(class="lg:fl-hidden")
      assert snippet =~ "<.navlist"
    end

    test "renders the rail interaction props" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "both",
            sidebar_resizable: "true",
            aside_resizable: "true"
        })

      assert snippet =~ " sidebar_resizable"
      assert snippet =~ " aside_resizable"

      # Absent rails omit the interaction props.
      expanded = ShellPlayground.snippet(%{ShellPlayground.defaults() | rails: "sidebar"})
      refute expanded =~ "sidebar_resizable"

      plain =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | sidebar_resizable: "true",
            aside_resizable: "true"
        })

      refute plain =~ "sidebar_resizable"
      refute plain =~ "aside_resizable"
    end

    test "renders navlist props on the navlist element" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            navlist_size: "lg",
            navlist_rail: "true",
            navlist_icon_only: "true"
        })

      assert snippet =~ ~s(<.navlist label="Main" size="lg" rail icon_only>)

      # Defaults are omitted: the navlist opens with just the label.
      default = ShellPlayground.snippet(%{ShellPlayground.defaults() | rails: "sidebar"})
      assert default =~ ~s(<.navlist label="Main">)
      refute default =~ ~s(size="lg" rail)

      # Without a sidebar, no navlist is rendered.
      no_rail = ShellPlayground.snippet(%{ShellPlayground.defaults() | navlist_size: "lg"})
      refute no_rail =~ "<.navlist"
    end

    test "renders the external bar above the shell and omits the header slot" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | header: "external",
            measure: "bleed",
            sticky_header: "true"
        })

      assert snippet =~ ~s(<.header id="app-bar" container>)
      refute snippet =~ "<:header>"
      refute snippet =~ "--fl-header-padding-inline"
      # The bar renders before the shell so it spans over the rails.
      assert String.split(snippet, "<.shell") |> hd() =~ ~s(<.header id="app-bar")
    end

    test "the banner renders above the external bar" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | header: "external",
            banner: "true"
        })

      refute snippet =~ "<:banner>"

      # The alert precedes the bar, which precedes the shell.
      alert_at = :binary.match(snippet, "<.alert") |> elem(0)
      bar_at = :binary.match(snippet, ~s(<.header id="app-bar")) |> elem(0)
      shell_at = :binary.match(snippet, "<.shell") |> elem(0)
      assert alert_at < bar_at and bar_at < shell_at

      # Without the bar the banner keeps its slot inside the shell.
      in_shell = ShellPlayground.snippet(%{ShellPlayground.defaults() | banner: "true"})
      assert in_shell =~ "<:banner>"
    end

    test "the external bar snippet carries the rail inline padding when rails are present" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | header: "external",
            rails: "sidebar"
        })

      assert snippet =~
               ~s{style="--fl-header-padding-inline: var(--fl-shell-padding, var(--fl-spacing-lg))"}
    end

    test "the footer snippet follows its own setting, not the header's" do
      # Footer external stays full-width (the default position, so no attr)
      # and carries the bar's padding override, even with an internal header.
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | footer: "external",
            rails: "sidebar"
        })

      refute snippet =~ "footer_position"

      assert snippet =~
               ~s{style="--fl-shell-footer-padding-inline: var(--fl-shell-padding, var(--fl-spacing-lg))"}

      # Footer internal renders in the column even with an external header.
      internal =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | header: "external",
            footer: "internal",
            rails: "sidebar"
        })

      assert internal =~ ~s(footer_position="column")
      refute internal =~ "--fl-shell-footer-padding-inline"

      # The footer off means neither appears.
      no_footer =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar"
        })

      refute no_footer =~ "footer_position"
      refute no_footer =~ "--fl-shell-footer-padding-inline"
      refute no_footer =~ "<:footer>"
    end

    test "renders banner, aside, and footer slots when enabled" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | banner: "true",
            rails: "aside",
            footer: "internal"
        })

      assert snippet =~ "<:banner>"
      assert snippet =~ "<.alert"
      assert snippet =~ "<:aside>"
      assert snippet =~ "<:footer>"
    end

    test "renders region surfaces only when the region is present" do
      # The footer surface is omitted while the footer slot is off.
      snippet = ShellPlayground.snippet(%{ShellPlayground.defaults() | footer_surface: "soft"})
      refute snippet =~ "footer_surface"

      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | rails: "sidebar",
            sidebar_surface: "soft",
            footer: "internal",
            footer_surface: "soft",
            header_surface: "strong"
        })

      assert snippet =~ ~s(sidebar_surface="soft")
      assert snippet =~ ~s(footer_surface="soft")
      assert snippet =~ ~s(<.header sticky={false} surface="strong">)

      # The external bar carries the same header surface.
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | header: "external",
            header_surface: "strong"
        })

      assert snippet =~ ~s(<.header id="app-bar" sticky={false} surface="strong">)
    end

    test "the default config produces a snippet" do
      snippet = ShellPlayground.snippet(ShellPlayground.defaults())
      assert snippet =~ "<.shell"
      assert snippet =~ "</.shell>"
      assert snippet =~ "<.page_header"
      assert snippet =~ "<.page_content>"
    end

    test "tailwind flavor replaces fl-* utilities with Tailwind equivalents" do
      config = ShellPlayground.defaults()
      snippet = ShellPlayground.snippet(config, :tailwind)
      quote = <<34>>

      # No fl-* utility classes remain in class attributes.
      # Split on quotes to extract class attribute values.
      class_attrs =
        snippet
        |> String.split(quote)
        |> Enum.with_index()
        |> Enum.filter(fn {_part, idx} -> rem(idx, 2) == 1 end)
        |> Enum.map(fn {part, _idx} -> part end)
        |> Enum.filter(&String.contains?(&1, " "))

      for attr <- class_attrs do
        refute attr =~ "fl-stack"
        refute attr =~ "fl-grid"
        refute attr =~ "fl-cluster"
        refute attr =~ "fl-gap-"
        refute attr =~ "fl-text-"
        refute attr =~ "fl-font-"
        refute attr =~ "fl-items-"
        refute attr =~ "fl-uppercase"
      end

      # Key transformations are present
      assert snippet =~ "flex flex-col"
      assert snippet =~ "font-semibold"
      assert snippet =~ "text-xs"
      assert snippet =~ "gap-3"
    end

    test "flint flavor keeps fl-* utilities (default)" do
      config = ShellPlayground.defaults()
      assert ShellPlayground.snippet(config) == ShellPlayground.snippet(config, :flint)
      assert ShellPlayground.snippet(config, :flint) =~ "fl-stack"
      assert ShellPlayground.snippet(config, :flint) =~ "fl-font-semibold"
    end
  end
end
