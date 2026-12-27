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

    test "rejects invalid values" do
      refute ShellPlayground.valid_value?(:layout, "grid")
      refute ShellPlayground.valid_value?(:layout, nil)
      refute ShellPlayground.valid_value?(:unknown, "page")
    end
  end

  describe "presets" do
    test "every preset is a complete, valid config" do
      for %{id: id} <- ShellPlayground.presets() do
        config = ShellPlayground.preset(id)

        assert Map.keys(config) |> Enum.sort() == Enum.sort(ShellPlayground.fields())

        for field <- ShellPlayground.fields() do
          assert ShellPlayground.valid_value?(field, Map.fetch!(config, field))
        end
      end
    end

    test "unknown preset returns nil" do
      assert ShellPlayground.preset("nope") == nil
      assert ShellPlayground.preset(nil) == nil
    end

    test "the named presets cover the matrix rows they advertise" do
      docs = ShellPlayground.preset("docs")
      assert docs.layout == "page"
      assert docs.rails == "sidebar"
      assert docs.sidebar_position == "start"
      assert docs.measure == "bleed"
      assert docs.sticky_header == "true"

      dashboard = ShellPlayground.preset("dashboard")
      assert dashboard.layout == "app"
      assert dashboard.rails == "both"
      assert dashboard.measure == "fluid"

      marketing = ShellPlayground.preset("marketing")
      assert marketing.rails == "none"
      assert marketing.external_bar == "true"
      assert marketing.measure == "inset-main"

      inbox = ShellPlayground.preset("inbox")
      assert inbox.layout == "app"
      assert inbox.rails == "sidebar"
      assert inbox.sidebar_position == "end"
      assert inbox.collapse == "always"
    end
  end

  describe "from_params and to_params" do
    test "round-trips the defaults" do
      config = ShellPlayground.defaults()
      assert config |> ShellPlayground.to_params() |> ShellPlayground.from_params() == config
    end

    test "round-trips every preset through its preset param" do
      for %{id: id} <- ShellPlayground.presets() do
        config = ShellPlayground.preset(id)
        assert ShellPlayground.to_params(config) == %{"preset" => id}
        assert ShellPlayground.from_params(%{"preset" => id}) == config
      end
    end

    test "round-trips a customized config through full field params" do
      config = %{ShellPlayground.defaults() | layout: "app", gap: "lg", footer: "true"}
      params = ShellPlayground.to_params(config)

      refute Map.has_key?(params, "preset")
      assert ShellPlayground.from_params(params) == config
    end

    test "applies field overrides over a preset base" do
      config =
        ShellPlayground.from_params(%{
          "preset" => "docs",
          "gap" => "lg",
          "collapse" => "never"
        })

      assert config.measure == "bleed"
      assert config.gap == "lg"
      assert config.collapse == "never"
    end

    test "ignores invalid values and unknown presets" do
      assert ShellPlayground.from_params(%{"preset" => "nope", "layout" => "grid"}) ==
               ShellPlayground.defaults()

      assert ShellPlayground.from_params(%{"layout" => "app", "gap" => "huge"}) ==
               %{ShellPlayground.defaults() | layout: "app"}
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

    test "rail sizes accept presets, pixel numbers, and CSS lengths" do
      base = %{ShellPlayground.defaults() | rails: "both"}

      assert ShellPlayground.shell_props(%{base | sidebar_size: "sm"}).shell.sidebar_size == "sm"
      assert ShellPlayground.shell_props(%{base | sidebar_size: "320"}).shell.sidebar_size == 320

      assert ShellPlayground.shell_props(%{base | sidebar_size: "20rem"}).shell.sidebar_size ==
               "20rem"

      assert ShellPlayground.shell_props(%{base | aside_size: "lg"}).shell.aside_size == "lg"
      assert ShellPlayground.shell_props(%{base | aside_size: "320"}).shell.aside_size == 320
    end

    test "gap, surfaces, dividers, outline, and collapse map to shell props" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | gap: "lg",
            surface: "soft",
            sidebar_surface: "transparent",
            aside_surface: "strong",
            dividers: "false",
            outline: "false",
            collapse: "xl"
        })

      assert props.shell.gap == "lg"
      assert props.shell.surface == "soft"
      assert props.shell.sidebar_surface == "transparent"
      assert props.shell.aside_surface == "strong"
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

    test "chrome flags map to slots" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | banner: "true",
            footer: "true",
            header: "false"
        })

      assert props.slots.banner?
      assert props.slots.footer?
      refute props.slots.header?
    end

    test "an external bar replaces the header slot" do
      props =
        ShellPlayground.shell_props(%{
          ShellPlayground.defaults()
          | external_bar: "true",
            header: "true"
        })

      assert props.external_bar?
      refute props.slots.header?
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
    end

    test "the app layout is bounded to the preview pane" do
      assert ShellPlayground.shell_props(%{ShellPlayground.defaults() | layout: "app"}).shell_class ==
               "fl-flex-1 fl-min-h-0"

      assert ShellPlayground.shell_props(ShellPlayground.defaults()).shell_class == "fl-flex-1"
    end
  end

  describe "snippet/1" do
    test "renders only non-default shell props" do
      snippet = ShellPlayground.snippet(ShellPlayground.defaults())

      assert snippet =~ ~s(<.shell id="app-shell">)
      refute snippet =~ "layout="
      refute snippet =~ "gap="
      refute snippet =~ "collapse="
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

    test "renders the external bar above the shell and omits the header slot" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | external_bar: "true",
            header: "false",
            measure: "bleed",
            sticky_header: "true"
        })

      assert snippet =~ ~s(<.header id="app-bar" container>)
      refute snippet =~ "<:header>"
      # The bar renders before the shell so it spans over the rails.
      assert String.split(snippet, "<.shell") |> hd() =~ ~s(<.header id="app-bar")
    end

    test "renders banner, aside, and footer slots when enabled" do
      snippet =
        ShellPlayground.snippet(%{
          ShellPlayground.defaults()
          | banner: "true",
            rails: "aside",
            footer: "true"
        })

      assert snippet =~ "<:banner>"
      assert snippet =~ "<.alert"
      assert snippet =~ "<:aside>"
      assert snippet =~ "<:footer>"
    end

    test "every preset produces a snippet" do
      for %{id: id} <- ShellPlayground.presets() do
        snippet = ShellPlayground.snippet(ShellPlayground.preset(id))
        assert snippet =~ "<.shell"
        assert snippet =~ "</.shell>"
        assert snippet =~ "<.page_header"
        assert snippet =~ "<.page_content>"
      end
    end
  end
end
