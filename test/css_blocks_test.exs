defmodule FlintUI.CSSBlocksTest do
  use ExUnit.Case, async: true

  alias FlintUI.CSSBlocks
  alias FlintUI.Registry.Block

  test "instantiates rule templates once per value" do
    block =
      Block.new(
        prop: :size,
        values: ~w(sm md),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--_height", "var(--fl-control-height-{value})"}]
          }
        ]
      )

    css = CSSBlocks.render_block(block, "data-control")

    assert css =~ ~s([data-control][data-size="sm"] {)
    assert css =~ "--_height: var(--fl-control-height-sm);"
    assert css =~ ~s([data-control][data-size="md"] {)
    assert css =~ "--_height: var(--fl-control-height-md);"
  end

  test "selector segments are trimmed and joined before placeholder expansion" do
    block =
      Block.new(
        prop: :size,
        values: ~w(sm),
        rules: [
          %{
            selector: [
              "  [{marker}][data-size=\"{value}\"]  ",
              "> [data-part=\"row\"]",
              ":is([data-part=\"outer_prefix\"], [data-part=\"outer_suffix\"])"
            ],
            declarations: [{"display", "flex"}]
          }
        ]
      )

    css = CSSBlocks.render_block(block, "data-control")

    assert css =~
             ~s|[data-control][data-size="sm"] > [data-part="row"] :is([data-part="outer_prefix"], [data-part="outer_suffix"]) {|

    assert css =~ "display: flex;"
  end

  test "selector segment lists must contain non-blank strings" do
    for selector <- [[], [" "], ["[data-root]", 1]] do
      assert_raise ArgumentError, ~r/:selector/, fn ->
        Block.new(
          prop: :size,
          values: ~w(sm),
          rules: [%{selector: selector, declarations: []}]
        )
      end
    end
  end

  test "renders every rule template for each value" do
    css = CSSBlocks.render_block(Block.field_size(), "data-field")

    assert css =~ ~s([data-field][data-size="xl"] [data-field-control] {)
    assert css =~ "min-block-size: var(--fl-control-height-xl);"
    assert css =~ "padding-inline: var(--fl-field-padding-x-xl);"
  end

  test "overrides replace the declaration for specific values only" do
    css = CSSBlocks.render_block(Block.radius(), "data-control")

    assert css =~ ~s([data-control][data-radius="none"] {\n        --fl-control-radius: 0;)
    assert css =~ "--fl-control-radius: var(--fl-radius-xs);"
    refute css =~ "fl-radius-none"
  end

  test "the field text size step follows its overrides" do
    css = CSSBlocks.render_block(Block.field_size(), "data-field")

    assert css =~
             ~s|[data-field][data-size="sm"] {\n        --fl-field-text-size: var(--fl-font-size-xs);|

    assert css =~
             ~s|[data-field][data-size="xl"] {\n        --fl-field-text-size: var(--fl-font-size-md);|
  end

  test "splice replaces the marker line and leaves the rest untouched" do
    source =
      "@layer components {\n    /* flint:blocks */\n    [data-control] { color: red; }\n}\n"

    owner = %{blocks: [Block.radius()], marker: "data-control"}
    spliced = CSSBlocks.splice(source, owner)

    refute spliced =~ "flint:blocks"
    assert spliced =~ ~s([data-control][data-radius="xl"] {)
    assert spliced =~ "[data-control] { color: red; }"
    assert spliced =~ "@layer components {"
  end

  test "the assembled theme splices the registry blocks into the primitive parts" do
    css = FlintUI.Generator.theme_source()

    refute css =~ "flint:blocks"
    assert css =~ ~s([data-control][data-size="xs"] {)

    assert css =~
             "--_inset-square-inline: calc(-1 * ((var(--fl-control-height-xs) - var(--fl-control-icon-xs)) / 2));"

    assert css =~ ~s([data-field][data-size="md"] [data-field-control] {)
    assert css =~ ~s([data-field][data-radius="none"] {)
  end

  test "entry blocks render against the data-element marker" do
    css =
      CSSBlocks.render(%{blocks: [Block.calendar_size()], marker: ~s(data-element="calendar")})

    assert css =~ ~s([data-element="calendar"][data-size="xs"] {)
    assert css =~ "--_fl-calendar-cell: var(--fl-control-height-xs);"
    refute css =~ "[[data-element"
  end

  test "nil overrides omit the declaration for that value" do
    css = CSSBlocks.render_block(Block.calendar_size(), ~s(data-element="calendar"))

    assert css =~
             ~s|[data-element="calendar"][data-size="xs"] {\n        --_fl-calendar-cell: var(--fl-control-height-xs);\n        --_fl-calendar-font-size: var(--fl-font-size-xs);\n        --_fl-calendar-line-height: var(--fl-line-height-xs);\n        --_fl-calendar-weekday-size: calc(var(--fl-font-size-xs) * 0.9);|

    sm_rule =
      css
      |> String.split(~s([data-element="calendar"][data-size="sm"] {))
      |> Enum.at(1)
      |> String.split("}")
      |> hd()

    refute sm_rule =~ "weekday-size"
    assert css =~ "--_fl-calendar-font-size: var(--fl-font-size-sm);"
  end

  test "the assembled theme splices entry blocks into component stylesheets" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="calendar"][data-size="xl"] {)
    assert css =~ "--_fl-calendar-cell: var(--fl-control-height-xl);"
    assert css =~ ~s([data-element="calendar"][data-radius="md"] {)
    assert css =~ "--_fl-calendar-cell-radius: var(--fl-radius-md);"
    refute css =~ "flint:blocks"
  end

  test "literal scales render per-value overrides (badge)" do
    entry = FlintUI.Registry.Badge.entry()
    css = CSSBlocks.render(%{blocks: entry.blocks, marker: ~s(data-element="badge")})

    assert css =~
             ~s|[data-element="badge"][data-size="xs"] {\n        --_badge-size: var(--fl-badge-height-xs);\n        --_badge-padding: calc(var(--fl-spacing) * 1);|

    assert css =~ "font-size: 0.625rem;"

    assert css =~
             ~s([data-element="badge"][data-size="xs"] > [data-element="icon"] {\n        --fl-icon-size: 0.625rem;)

    assert css =~ "--_badge-padding: calc(var(--fl-spacing) * 2.5);"
    assert css =~ "--fl-icon-size: 1.125rem;"
    # md keeps the template defaults
    assert css =~
             ~s([data-element="badge"][data-size="md"] > [data-element="icon"] {\n        --fl-icon-size: 0.875rem;)
  end

  test "custom radius selectors and multi-rule size scales (checkbox, input)" do
    checkbox = FlintUI.Registry.Checkbox.entry()
    css = CSSBlocks.render(%{blocks: checkbox.blocks, marker: ~s(data-element="checkbox")})

    assert css =~ ~s([data-element="checkbox"][data-radius="md"][data-checkbox] {)

    assert css =~
             ~s([data-element="checkbox"][data-size="xl"][data-variant][data-control-position="end"] > [data-part="label_group"] {)

    assert css =~ "grid-template-columns: minmax(0, 1fr) var(--fl-control-icon-xl);"
    refute css =~ ~s([data-element="checkbox"][data-size="md"])

    input = FlintUI.Registry.Input.entry()
    css = CSSBlocks.render(%{blocks: input.blocks, marker: ~s(data-element="input")})

    assert css =~
             ~s|[data-element="input"][data-size="sm"][data-input] > [data-part="row"] > :is([data-part="outer_prefix"], [data-part="outer_suffix"]) {|

    assert css =~ "--_input-addon-padding: var(--fl-field-padding-x-sm);"

    assert css =~
             ~s([data-element="input"][data-size="lg"][data-input][data-type="checkbox"] [data-part="indicator"] {)
  end

  test "the assembled theme splices the batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="checkbox"][data-size="xs"][data-checkbox] {)
    assert css =~ ~s([data-element="input"][data-size="xl"][data-input] {)
    assert css =~ ~s([data-element="badge"][data-size="sm"] {)
    assert css =~ ~s([data-element="badge"][data-radius="xl"] {)
    refute css =~ "flint:blocks"
  end

  test "the assembled theme splices the second batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="radio"][data-size="xs"][data-radio] {)
    assert css =~ ~s([data-element="radio"][data-radius="none"][data-radio] {)

    assert css =~
             ~s([data-element="switch"][data-size="xl"][data-switch] > [data-part="label_group"] {)

    assert css =~ ~s([data-element="avatar"][data-size="md"] {)
    assert css =~ "--fl-avatar-size: var(--fl-avatar-size-md);"
    assert css =~ ~s([data-element="avatar"][data-radius="xl"] {)
    assert css =~ ~s([data-element="icon"][data-size="sm"] {)
    assert css =~ "--fl-icon-size: var(--fl-control-icon-sm);"
    assert css =~ ~s([data-element="kbd"][data-size="xs"] {)
    assert css =~ "font-size: 0.625rem;"
    assert css =~ ~s([data-element="flag"][data-size="lg"] {)
    assert css =~ ~s([data-element="flag"][data-radius="sm"] {)
    assert css =~ "border-radius: 0.25rem;"
    refute css =~ "flint:blocks"
  end

  test "literal radius scales render direct properties (flag)" do
    entry = FlintUI.Registry.Flag.entry()
    css = CSSBlocks.render(%{blocks: entry.blocks, marker: ~s(data-element="flag")})

    assert css =~ ~s([data-element="flag"][data-radius="none"] {\n        border-radius: 0;)
    assert css =~ ~s([data-element="flag"][data-radius="md"] {\n        border-radius: 0.375rem;)
    assert css =~ ~s([data-element="flag"][data-radius="xl"] {\n        border-radius: 0.75rem;)
    refute css =~ ~s([data-element="flag"][data-radius="xs"])
  end

  test "the assembled theme splices the third batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="navbar"][data-navbar][data-size="xs"] {)
    assert css =~ "--__fl-navbar-item-padding-inline: var(--fl-control-padding-x-xs);"

    assert css =~
             ~s([data-element="navbar"][data-size="xl"] [data-element="navbar_menu"] > [data-part="trigger"] > [data-part="indicator"] {)

    assert css =~ ~s([data-element="group"][data-spacing="md"] {)
    assert css =~ "--fl-group-gap: calc(var(--fl-spacing) * 0.75);"
    assert css =~ ~s([data-element="group"][data-group][data-surface][data-radius="none"] {)
    assert css =~ "--_group-shell-radius: 0px;"
    assert css =~ ~s([data-element="container"][data-size="2xl"] {)
    assert css =~ "--fl-container-size: var(--fl-container-2xl);"

    assert css =~
             ~s([data-element="container"][data-size="fluid"] {\n        --fl-container-size: none;)

    refute css =~ ~s([data-element="container"][data-size="6xl"])

    assert css =~
             ~s([data-element="toggle_group"][data-toggle_group][data-surface][data-radius="xl"] {)

    assert css =~
             ~s([data-element="toggle_group"][data-toggle_group][data-surface][data-fit] > [data-part="item"][data-size="md"] {)

    refute css =~ "flint:blocks"
  end

  test "stepped mappings render per-value overrides (navbar)" do
    entry = FlintUI.Registry.Navbar.entry()
    css = CSSBlocks.render(%{blocks: entry.blocks, marker: ~s(data-element="navbar")})

    assert css =~ "--__fl-navbar-item-padding-inline: var(--fl-control-padding-x-md);"
    assert css =~ "--__fl-navbar-item-padding-inline: var(--fl-control-padding-x-lg);"
    assert css =~ "font-size: var(--fl-control-font-size-md);"
    assert css =~ "gap: var(--fl-control-gap-lg);"
    # menu trigger gap exists only for xs and sm
    trigger_gaps =
      Regex.scan(
        ~r/\[data-size="(\w+)"\] \[data-element="navbar_menu"\] > \[data-part="trigger"\] \{/,
        css
      )

    assert Enum.map(trigger_gaps, &Enum.at(&1, 1)) |> Enum.sort() == ["sm", "xs"]
  end

  test "the assembled theme splices the fourth batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="progress"][data-size="xs"][data-progress] {)
    assert css =~ "--fl-progress-height: 0.125rem;"

    assert css =~
             ~s([data-element="progress"][data-radius="full"][data-progress] > [data-part="track"] {)

    assert css =~ "border-radius: var(--fl-radius-full);"
    assert css =~ ~s([data-element="progress_group"][data-size="xl"][data-progress_group] {)
    assert css =~ "--fl-progress-group-dot-size: 0.625rem;"
    assert css =~ ~s([data-element="color_swatch"][data-size="lg"] {)
    assert css =~ "--fl-color-swatch-size: 1.5rem;"
    assert css =~ ~s([data-element="color_swatch"][data-radius="full"] {)

    assert css =~
             ~s([data-element="tabs"][data-size="xl"] > [data-part="tablist"] > [data-part="tab"][data-tabs-tab] {)

    assert css =~ "height: var(--fl-control-height-xl);"
    assert css =~ ~s([data-element="number"][data-size="4xl"] {)
    assert css =~ "--fl-number-font-size: var(--fl-font-size-4xl);"
    assert css =~ ~s([data-element="drawer"][data-size="full"] {)
    assert css =~ "--fl-drawer-size: 100%;"
    refute css =~ "flint:blocks"
  end

  test "seven-step radius scales include full (progress, color_swatch)" do
    progress = FlintUI.Registry.Progress.entry()
    css = CSSBlocks.render(%{blocks: progress.blocks, marker: ~s(data-element="progress")})

    assert css =~
             ~s([data-element="progress"][data-radius="none"][data-progress] > [data-part="track"] {\n        border-radius: 0;)

    assert css =~
             ~s|[data-element="progress"][data-radius="full"][data-progress] > [data-part="track"] {\n        border-radius: var(--fl-radius-full);|

    swatch = FlintUI.Registry.ColorSwatch.entry()
    css = CSSBlocks.render(%{blocks: swatch.blocks, marker: ~s(data-element="color_swatch")})

    assert css =~
             ~s|[data-element="color_swatch"][data-radius="full"] {\n        --_swatch-radius: var(--fl-radius-full);|
  end

  test "the assembled theme splices the fifth batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~
             ~s|[data-element="copy_button"][data-copy_button][data-size="xs"] > [data-part="states"] > :is([data-part="copy_state"], [data-part="success_state"], [data-part="error_state"]) {|

    assert css =~ "gap: var(--fl-control-gap-xs);"
    assert css =~ ~s([data-element="avatar_group"][data-size="xl"] > [data-element="avatar"] {)
    assert css =~ "--fl-avatar-size: var(--fl-avatar-size-xl);"
    assert css =~ ~s([data-element="select"][data-select][data-size="sm"] {)
    assert css =~ "--_select-control-height: var(--fl-control-height-sm);"
    assert css =~ ~s([data-element="close_button"][data-size="lg"] {)
    assert css =~ "--fl-close-button-icon-size: var(--fl-control-icon-lg);"
    assert css =~ ~s([data-element="number_input"][data-number_input][data-size="md"] {)
    assert css =~ "--_fl-number-input-padding: var(--fl-field-padding-x-md);"
    assert css =~ ~s([data-element="scroll_area"][data-size="xl"] {)
    assert css =~ "--fl-scroll-area-size: 12px;"
    assert css =~ ~s([data-element="separator"][data-size="xs"][data-separator] {)
    assert css =~ "--fl-separator-size: 1px;"
    assert css =~ ~s([data-element="label"][data-size="sm"][data-label] {)
    assert css =~ "font-size: var(--fl-control-font-size-sm);"
    assert css =~ ~s([data-element="known_date"][data-size="lg"][data-known_date] {)
    assert css =~ "--_known-date-padding: var(--fl-field-padding-x-lg);"
    assert css =~ ~s([data-element="data_list"][data-data_list][data-size="xl"] {)
    assert css =~ "line-height: var(--fl-line-height-xl);"
    refute css =~ "flint:blocks"
  end

  test "literal pixel scales render per-value overrides (scroll_area, separator)" do
    scroll_area = FlintUI.Registry.ScrollArea.entry()

    css =
      CSSBlocks.render(%{blocks: scroll_area.blocks, marker: ~s(data-element="scroll_area")})

    assert css =~
             ~s([data-element="scroll_area"][data-size="xs"] {\n        --fl-scroll-area-size: 4px;)

    assert css =~
             ~s([data-element="scroll_area"][data-size="md"] {\n        --fl-scroll-area-size: 8px;)

    assert css =~
             ~s([data-element="scroll_area"][data-size="xl"] {\n        --fl-scroll-area-size: 12px;)

    separator = FlintUI.Registry.Separator.entry()
    css = CSSBlocks.render(%{blocks: separator.blocks, marker: ~s(data-element="separator")})

    assert css =~
             ~s([data-element="separator"][data-size="sm"][data-separator] {\n        --fl-separator-size: 2px;)

    assert css =~
             ~s([data-element="separator"][data-size="lg"][data-separator] {\n        --fl-separator-size: 4px;)
  end

  test "the assembled theme splices the sixth batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-element="slider"][data-size="xs"][data-slider] {)
    assert css =~ "--_fl-slider-thumb-size: 0.875rem;"
    assert css =~ ~s([data-element="pagination"][data-size="lg"] [data-part="ellipsis"] {)

    assert css =~
             ~s([data-element="indicator"] [data-element="badge"][data-dot][data-size="xl"] {)

    assert css =~ "--_indicator-dot-scale: 18px;"
    assert css =~ ~s([data-element="progress_ring"][data-size="sm"][data-progress_ring] {)
    assert css =~ "--fl-progress-ring-size: 3rem;"
    assert css =~ ~s([data-element="progress_ring"][data-thickness="xl"][data-progress_ring] {)
    assert css =~ "--fl-progress-ring-thickness: 10;"
    assert css =~ ~s([data-element="modal"][data-size="full"] {)
    assert css =~ "--fl-modal-max-width: 100%;"
    assert css =~ ~s([data-element="timeline"][data-size="xl"] {)
    assert css =~ "--fl-timeline-marker-size: 2.5rem;"
    assert css =~ ~s([data-element="pin_input"][data-pin_input][data-size="lg"] {)
    assert css =~ "--_pin-cell-size: 2.75rem;"
    assert css =~ ~s([data-element="loading"][data-size="sm"] {)
    assert css =~ "width: 1rem;"
    assert css =~ ~s([data-element="table"][data-size="lg"] {)
    assert css =~ "--fl-table-padding-block: var(--fl-spacing-md);"
    assert css =~ ~s([data-element="empty"][data-size="lg"] {)
    assert css =~ "--fl-empty-media-size: 4.5rem;"

    assert css =~
             ~s|[data-element="date_picker"][data-size="xs"] > [data-part="row"] > :is([data-part="outer_prefix"], [data-part="outer_suffix"]) {|

    assert css =~ "--_fl-date-picker-addon-padding: var(--fl-field-padding-x-xs);"
    assert css =~ ~s([data-element="date_picker"][data-size="md"] [data-element="calendar"] {)

    assert css =~
             ~s([data-element="navlist"][data-size="lg"] [data-element="navlist_item"][data-navlist_item] > [data-part="content"] {)

    assert css =~ "min-block-size: 2.75rem;"

    assert css =~
             ~s|[data-element="navlist"][data-size="sm"] [data-element="navlist_group"][data-variant="nav"] > [data-part="row"] > :is([data-part="trigger"], [data-part="header"]) {|

    refute css =~ "flint:blocks"
  end

  test "named markers render only the blocks with the matching label" do
    entry = FlintUI.Registry.ProgressRing.entry()
    owner = %{blocks: entry.blocks, marker: ~s(data-element="progress_ring")}

    size_css = CSSBlocks.render(owner, "size")
    assert size_css =~ ~s([data-element="progress_ring"][data-size="xs"][data-progress_ring] {)
    refute size_css =~ "data-thickness"

    thickness_css = CSSBlocks.render(owner, "thickness")

    assert thickness_css =~
             ~s([data-element="progress_ring"][data-thickness="xs"][data-progress_ring] {)

    refute thickness_css =~ ~s([data-size=)

    source = "x\n/* flint:blocks size */\ny\n/* flint:blocks thickness */\nz\n"
    spliced = CSSBlocks.splice(source, owner)
    refute spliced =~ "flint:blocks"
    assert spliced =~ ~s([data-element="progress_ring"][data-size="xl"][data-progress_ring] {)

    assert spliced =~
             ~s([data-element="progress_ring"][data-thickness="xl"][data-progress_ring] {)

    assert spliced =~ "x\n"
    assert spliced =~ "z\n"
  end

  test "splice validates the marker and block label correspondence" do
    rule = %{selector: ~s([{marker}][data-size="{value}"]), declarations: [{"x", "1"}]}

    labeled =
      %{
        blocks: [Block.new(prop: :size, values: ~w(sm), label: "one", rules: [rule])],
        marker: "m"
      }

    assert_raise ArgumentError, ~r/match no block/, fn ->
      CSSBlocks.splice("/* flint:blocks two */", labeled)
    end

    two_labeled = %{
      blocks: [
        Block.new(prop: :size, values: ~w(sm), label: "one", rules: [rule]),
        Block.new(prop: :radius, values: ~w(sm), label: "two", rules: [rule])
      ],
      marker: "m"
    }

    assert_raise ArgumentError, ~r/match no flint:blocks marker/, fn ->
      CSSBlocks.splice("/* flint:blocks one */", two_labeled)
    end

    assert_raise ArgumentError, ~r/duplicate flint:blocks markers/, fn ->
      CSSBlocks.splice("/* flint:blocks one */\n/* flint:blocks one */", labeled)
    end
  end

  test "the calendar size scale takes a custom selector (date_picker bridge)" do
    entry = FlintUI.Registry.DatePicker.entry()
    bridge = Enum.find(entry.blocks, &(&1.label == "calendar"))

    css =
      CSSBlocks.render(%{blocks: [bridge], marker: ~s(data-element="date_picker")}, "calendar")

    assert css =~ ~s([data-element="date_picker"][data-size="xs"] [data-element="calendar"] {)
    assert css =~ "--_fl-calendar-weekday-size: calc(var(--fl-font-size-xs) * 0.9);"
    assert length(Regex.scan(~r/weekday-size/, css)) == 3
  end

  test "the assembled theme splices the seventh batch entries" do
    css = FlintUI.Generator.theme_source()

    assert css =~ ~s([data-typography][data-size="6xl"] {)
    assert css =~ "letter-spacing: var(--fl-font-tracking-tighter);"

    assert css =~
             ~s|[data-typography][data-size="xs"] {\n        font-size: var(--fl-font-size-xs);\n        line-height: var(--fl-line-height-xs);\n    }|

    assert css =~ ~s([data-typography][data-color="default"] {)
    assert css =~ "--fl-typography-color: var(--fl-color-text);"
    assert css =~ ~s([data-typography][data-weight="black"] {)
    assert css =~ ~s([data-typography][data-align="justify"] {)
    assert css =~ "text-align: justify;"
    assert css =~ ~s([data-element="stack"][data-gap="2xl"] {)
    assert css =~ "--fl-stack-gap: var(--fl-spacing-2xl);"
    assert css =~ ~s([data-element="stack"][data-justify="between"] {)
    assert css =~ "--fl-stack-justify: space-between;"
    assert css =~ ~s([data-element="stack"][data-shrink="lg"][data-pile] {)
    assert css =~ "--fl-stack-pile-shrink: 0.08;"
    assert css =~ ~s([data-element="cluster"][data-justify="split"] {)
    assert css =~ "--fl-cluster-justify: flex-start;"
    assert css =~ ~s([data-element="field_group"][data-field_group][data-gap="md"] {)
    assert css =~ ~s([data-element="item_group"][data-gap="xl"] {)
    assert css =~ ~s([data-element="page_content"][data-gap="lg"] {)
    assert css =~ ~s([data-element="shell"][data-gap="none"] {)
    assert css =~ "--fl-shell-gap: 0px;"

    assert css =~
             ~s([data-element="dropdown_item"][data-dropdown_item][data-intent="secondary"] {)

    assert css =~ "--fl-dropdown-item-text: var(--fl-color-gray-text);"
    assert css =~ ~s([data-element="alert"][data-spacing="xl"] {)
    assert css =~ "--fl-alert-gap: calc(var(--fl-spacing) * 3);"
    assert css =~ ~s([data-element="card"][data-spacing="xs"] {)
    assert css =~ "--fl-card-spacing: calc(var(--fl-spacing) * 3.5);"

    assert css =~
             ~s([data-element="textarea"][data-resize="both"][data-textarea] > [data-part="control"] {)

    assert css =~ "resize: both;"
    refute css =~ "flint:blocks"
  end

  test "the assembled theme shares the page content gap with prose through --fl-flow" do
    css = FlintUI.Generator.theme_source()

    assert css =~ "--fl-flow: var(--fl-page-content-gap);"
    assert css =~ "--fl-prose-flow: var(--fl-flow, var(--fl-spacing-lg));"

    assert css =~
             ~s|[data-element="prose"][data-spacing="md"] {\n        --fl-prose-flow: var(--fl-flow, var(--fl-spacing-lg));|

    assert css =~
             ~s|[data-element="prose"][data-spacing="sm"] {\n        --fl-prose-flow: var(--fl-spacing-md);|

    assert css =~
             ~s|[data-element="prose"][data-spacing="lg"] {\n        --fl-prose-flow: var(--fl-spacing-xl);|
  end

  test "the shared gap scale renders spacing tokens with a literal zero" do
    css =
      CSSBlocks.render(%{
        blocks: [Block.gap_scale("--fl-stack-gap", ~w(0 xs sm))],
        marker: ~s(data-element="stack")
      })

    assert css =~ ~s|[data-element="stack"][data-gap="0"] {\n        --fl-stack-gap: 0;|

    assert css =~
             ~s|[data-element="stack"][data-gap="xs"] {\n        --fl-stack-gap: var(--fl-spacing-xs);|

    assert css =~
             ~s|[data-element="stack"][data-gap="sm"] {\n        --fl-stack-gap: var(--fl-spacing-sm);|

    shell = Block.gap_scale("--fl-shell-gap", ~w(none sm), zero_value: "none", zero: "0px")
    css = CSSBlocks.render(%{blocks: [shell], marker: ~s(data-element="shell")})
    assert css =~ ~s|[data-element="shell"][data-gap="none"] {\n        --fl-shell-gap: 0px;|

    assert css =~
             ~s|[data-element="shell"][data-gap="sm"] {\n        --fl-shell-gap: var(--fl-spacing-sm);|
  end

  test "the assembled theme splices the responsive collapse scales" do
    css = FlintUI.Generator.theme_source()

    assert css =~ "@media (min-width: 40rem) {"
    assert css =~ "@media (max-width: 95.999rem) {"

    assert css =~
             ~s|        [data-element="shell"]:is([data-collapse="xl"], [data-collapse="2xl"]) > [data-part="body"] > [data-part="aside"] {|

    assert css =~ "--fl-shell-offset: 0px;"

    assert css =~
             ~s|        [data-element="header"][data-collapse="xl"]:has(> [data-part="bar"] > :is([data-part="nav"], [data-part="mobile"])) > [data-part="bar"],
        [data-element="header"][data-collapse="2xl"]:has(> [data-part="bar"] > :is([data-part="nav"], [data-part="mobile"])) > [data-part="bar"] {|

    assert css =~
             ~s| [data-element="header"]:is([data-collapse="sm"], [data-collapse="md"], [data-collapse="lg"], [data-collapse="xl"], [data-collapse="2xl"])|

    assert css =~
             "--_fl-shell-sidebar-expanded: var(--_fl-shell-sidebar-drag-size, var(--fl-shell-sidebar-size-2xl));"

    assert css =~ "--_fl-shell-sidebar-column: var(--_fl-shell-sidebar-expanded);"

    refute css =~ "flint:blocks"
  end

  test "media maps wrap each value's rules in its condition" do
    block =
      Block.new(
        prop: :collapse,
        values: ~w(sm md),
        media: %{"sm" => "min-width: 40rem", "md" => "min-width: 48rem"},
        rules: [
          %{
            selector: ~s([{marker}][data-collapse="{value}"]),
            declarations: [{"display", "none"}]
          }
        ]
      )

    css = CSSBlocks.render(%{blocks: [block], marker: ~s(data-element="shell")})

    assert css =~
             ~s|    @media (min-width: 40rem) {
        [data-element="shell"][data-collapse="sm"] {
            display: none;
        }
    }|

    assert css =~ "@media (min-width: 48rem) {"
  end

  test "values_from expands the cumulative attribute list and reverse flips the order" do
    block =
      Block.new(
        prop: :collapse,
        values: ~w(sm md lg),
        reverse: true,
        media: %{"sm" => "max-width: 1rem", "md" => "max-width: 2rem", "lg" => "max-width: 3rem"},
        rules: [
          %{
            selector: ~s|[{marker}]:is({values_from})|,
            declarations: [{"display", "none"}]
          }
        ]
      )

    css = CSSBlocks.render(%{blocks: [block], marker: ~s(data-element="shell")})

    # Reverse order: the largest value renders first with the shortest list.
    assert css =~
             ~s|    @media (max-width: 3rem) {
        [data-element="shell"]:is([data-collapse="lg"]) {|

    assert css =~
             ~s|[data-element="shell"]:is([data-collapse="sm"], [data-collapse="md"], [data-collapse="lg"])|

    assert elem(:binary.match(css, "@media (max-width: 3rem)"), 0) <
             elem(:binary.match(css, "@media (max-width: 1rem)"), 0)
  end

  test "cumulative rules repeat the whole selector per remaining value" do
    block =
      Block.new(
        prop: :collapse,
        values: ~w(sm md lg),
        rules: [
          %{
            selector: ~s([{marker}][data-collapse="{value}"] > [data-part="bar"]),
            cumulative: true,
            declarations: [{"display", "flex"}]
          }
        ]
      )

    css = CSSBlocks.render(%{blocks: [block], marker: ~s(data-element="header")})

    assert css =~
             ~s|[data-element="header"][data-collapse="sm"] > [data-part="bar"],
    [data-element="header"][data-collapse="md"] > [data-part="bar"],
    [data-element="header"][data-collapse="lg"] > [data-part="bar"] {|

    assert css =~ ~s|[data-element="header"][data-collapse="lg"] > [data-part="bar"] {|
  end

  test "rule-level overrides refine a single rule after the block overrides" do
    block =
      Block.new(
        prop: :collapse,
        values: ~w(sm xl),
        overrides: %{"xl" => [{"display", "block"}]},
        rules: [
          %{
            selector: ~s([{marker}][data-collapse="{value}"]),
            declarations: [{"display", "none"}, {"animation", "fade"}]
          },
          %{
            selector: ~s([{marker}][data-collapse="{value}"] > [data-part="nav"]),
            declarations: [{"display", "none"}, {"animation", "fade"}],
            overrides: %{"xl" => [{"animation", nil}]}
          }
        ]
      )

    css = CSSBlocks.render(%{blocks: [block], marker: ~s(data-element="header")})

    # The block override applies to both rules; the rule override drops the
    # animation only from the second rule.
    assert css =~ ~s|[data-element="header"][data-collapse="xl"] {
        display: block;
        animation: fade;|

    assert css =~
             ~s|[data-element="header"][data-collapse="xl"] > [data-part="nav"] {
        display: block;
    }|
  end

  test "the assembled theme splices the pile scales" do
    css = FlintUI.Generator.theme_source()

    assert css =~
             ~s|[data-element="stack"][data-pile][data-stack] > :nth-last-child(4) {
        translate: 0 calc(var(--fl-stack-pile-offset) * 3);|

    assert css =~
             ~s|[data-element="stack"][data-pile][data-stack] > :nth-last-child(2) {
        translate: 0 var(--fl-stack-pile-offset);|

    assert css =~
             ~s|[data-element="stack"][data-depth="strong"][data-pile] > :nth-last-child(5) {
        filter: brightness(0.76);|

    assert css =~
             ~s|[data-element="stack"][data-limit="4"][data-pile] > :nth-last-child(n + 5) {|

    assert css =~
             "max(0px, calc(var(--fl-stack-pile-offset) * -3)) max(0px, calc(var(--fl-stack-pile-offset) * 3))"

    assert css =~
             "max(0px, calc(var(--fl-stack-pile-offset) * -1)) max(0px, var(--fl-stack-pile-offset))"

    refute css =~ "flint:blocks"
  end

  test "arithmetic placeholders offset numeric values and raise otherwise" do
    block =
      Block.new(
        prop: :limit,
        values: ~w(2 3),
        rules: [
          %{
            selector: ~s|[{marker}][data-limit="{value}"] > :nth-last-child(n + {value+1})|,
            declarations: [{"padding-block", "calc(var(--fl-stack-pile-offset) * {value-1})"}]
          }
        ]
      )

    css = CSSBlocks.render(%{blocks: [block], marker: ~s(data-element="stack")})
    assert css =~ ~s|:nth-last-child(n + 3) {|
    assert css =~ ~s|:nth-last-child(n + 4) {|
    assert css =~ "calc(var(--fl-stack-pile-offset) * 1)"
    assert css =~ "calc(var(--fl-stack-pile-offset) * 2)"

    bad =
      Block.new(
        prop: :depth,
        values: ~w(soft),
        rules: [
          %{
            selector: ~s([{marker}][data-depth="{value}"]),
            declarations: [{"z-index", "{value-1}"}]
          }
        ]
      )

    assert_raise ArgumentError, ~r/numeric value/, fn ->
      CSSBlocks.render(%{blocks: [bad], marker: ~s(data-element="stack")})
    end
  end
end
