defmodule FlintUIDocsWeb.Enhancement.ControlsTest do
  use ExUnit.Case, async: true

  alias FlintUIDocsWeb.Enhancement.Controls
  alias FlintUIDocsWeb.Enhancement.Components.Button

  setup do
    {:ok, document} = FlintUI.Docs.Component.fetch(:button)
    spec = Enum.find(Button.examples(), &(&1.id == "button-basic"))
    {:ok, document: document, spec: spec}
  end

  test "control schema comes from component metadata", %{document: document, spec: spec} do
    controls = Controls.resolve(document, spec)

    assert Enum.map(controls, &{&1.key, &1.kind, &1.default}) == [
             {:variant, :select, "surface"},
             {:color, :custom_select, "neutral"},
             {:size, :select, "md"},
             {:radius, :select, "md"},
             {:pill, :boolean, false}
           ]

    variant = Enum.find(controls, &(&1.key == :variant))
    assert variant.values == ["solid", "soft", "subtle", "surface", "outline", "ghost", "link"]
    assert variant.label == "Variant"

    color = Enum.find(controls, &(&1.key == :color))
    assert color.allow_custom
  end

  test "initial props merge metadata defaults with example overrides", %{
    document: document,
    spec: spec
  } do
    spec = %{spec | initial: %{variant: "solid", color: "#1D72FE"}}
    props = Controls.initial_props(document, spec)

    assert props.variant == "solid"
    assert props.color == "#1D72FE"
    assert props.size == "md"
    assert props.radius == "md"
    assert props.pill == false
  end

  test "select and boolean params update props", %{document: document, spec: spec} do
    current = Controls.initial_props(document, spec)

    params = %{
      "variant" => "solid",
      "color_preset" => "neutral",
      "color_custom" => "",
      "size" => "lg",
      "radius" => "xl",
      "pill" => "true"
    }

    assert {:ok, props} = Controls.update_props(document, spec, current, params)
    assert props.variant == "solid"
    assert props.color == "neutral"
    assert props.size == "lg"
    assert props.radius == "xl"
    assert props.pill == true
  end

  test "custom colors are validated", %{document: document, spec: spec} do
    current = Controls.initial_props(document, spec)

    assert {:ok, props} =
             Controls.update_props(document, spec, current, %{
               "color_preset" => "custom",
               "color_custom" => "#1D72FE"
             })

    assert props.color == "#1D72FE"

    assert :error =
             Controls.update_props(document, spec, current, %{
               "color_preset" => "custom",
               "color_custom" => "not-a-color"
             })
  end

  test "invalid preset values are rejected", %{document: document, spec: spec} do
    current = Controls.initial_props(document, spec)

    assert :error = Controls.update_props(document, spec, current, %{"variant" => "invalid"})
  end

  test "base and content attrs also derive controls", %{document: document, spec: spec} do
    base_spec = %{spec | controls: [:disabled]}
    assert [%{kind: :boolean, default: false}] = Controls.resolve(document, base_spec)

    assert {:ok, %{disabled: true}} =
             Controls.update_props(document, base_spec, %{disabled: false}, %{
               "disabled" => "true"
             })

    content_spec = %{spec | controls: [:text]}
    assert [%{kind: :text, default: nil}] = Controls.resolve(document, content_spec)

    assert {:ok, %{text: "Save"}} =
             Controls.update_props(document, content_spec, %{text: nil}, %{"text" => "Save"})
  end

  test "multi values are validated and normalized", %{document: document, spec: spec} do
    spec = %{spec | controls: [:inset]}
    current = Controls.initial_props(document, spec)

    assert {:ok, %{inset: "top bottom"}} =
             Controls.update_props(document, spec, current, %{"inset" => "top   bottom"})

    assert {:ok, %{inset: false}} =
             Controls.update_props(document, spec, current, %{"inset" => ""})

    assert :error =
             Controls.update_props(document, spec, current, %{"inset" => "top sideways"})
  end
end
