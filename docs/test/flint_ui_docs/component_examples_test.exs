defmodule FlintUIDocs.ComponentExamplesTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.ComponentExamples

  @example_ids [
    "button-basic",
    "button-actions-and-links",
    "button-pending-save",
    "button-slots-and-triggers",
    "button-icon-only",
    "button-group",
    "button-custom-color"
  ]

  test "Button canonical examples have stable IDs and static code fallbacks" do
    {:ok, document} = FlintUI.Docs.Component.fetch(:button)

    blocks = ComponentExamples.blocks(document)
    examples = Enum.filter(blocks, &(&1.type == :example))

    assert ComponentExamples.ids(document) == @example_ids
    assert Enum.map(examples, & &1.id) == @example_ids
    assert examples |> Enum.map(& &1.id) |> Enum.uniq() |> length() == length(@example_ids)
    assert Enum.all?(examples, &(&1.html =~ "<pre"))
    refute Enum.any?(blocks, &(&1.html =~ "flint:example"))

    code =
      examples
      |> Enum.map_join(& &1.html)
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("pre code")
      |> LazyHTML.text()

    assert code =~ "<.button>Save</.button>"
    assert code =~ ~s(<.button loading={@saving} phx-click="save">Save</.button>)
    assert code =~ ~s(<.group label="Save options" attached>)
  end
end
