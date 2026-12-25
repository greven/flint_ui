defmodule FlintUI.Docs.ComponentTest do
  use ExUnit.Case, async: true

  alias FlintUI.Docs.Component
  alias FlintUI.Registry.Entry

  test "builds the Button document from canonical sources" do
    assert {:ok, document} = Component.fetch(:button)

    assert document.id == :button
    assert document.title == "Button"

    assert document.summary ==
             "Renders a button that performs an action, or a link styled as a button."

    assert document.base_module == FlintUI.Base.Button
    assert document.meta == FlintUI.Base.Button.meta()
    assert document.behavior == nil

    assert Enum.map(document.prose.sections, & &1.key) == [:usage, :examples, :accessibility]
    assert Enum.map(document.keyboard, & &1.keys) == ["Tab", "Enter", "Space"]

    assert Enum.map(document.base_api.attrs, & &1.name) == [
             :disabled,
             :loading,
             :rest,
             :trigger,
             :type
           ]

    assert Enum.map(document.base_api.slots, & &1.name) == [:inner_block, :indicator]

    assert Enum.map(document.styled_api.props, &{&1.name, &1.hook})[:variant] ==
             "data-variant"

    assert Enum.map(document.styled_api.content_attrs, & &1.name) == [:icon, :text]
    assert Enum.map(document.styled_api.extra_slots, & &1.name) == [:leading, :trailing]
    assert Enum.any?(document.styled_api.vars, &(&1.name == "--fl-control-color"))
    assert document.styled_api.primitives == [:control]
    assert document.relations.related == [:group]
    assert document.relations.dependencies == [:icon]

    inner_block = Enum.find(document.styled_api.slots, &(&1.name == :inner_block))
    refute inner_block.required
  end

  test "rejects unknown components and unavailable or missing docs" do
    assert {:error, {:unknown_component, :missing}} = Component.fetch(:missing)

    entry = FlintUI.Registry.get(:button)

    assert {:error, {:docs_chunk_unavailable, :button, :module_not_found}} =
             Component.new(%{entry | base: MissingDocsChunk})

    assert {:error, {:missing_docs, :button}} =
             Component.new(%{entry | base: FlintUI.Field})
  end

  test "rejects invalid relations" do
    entry = FlintUI.Registry.get(:button)

    assert {:error, {:invalid_relations, :button, [:missing]}} =
             Component.new(%{entry | related: [:missing]})
  end

  test "detects base identity and compiled styled metadata drift" do
    entry = FlintUI.Registry.get(:button)

    assert {:error, {:metadata_mismatch, :button, %{key: :base_module}}} =
             Component.new(%{entry | base: FlintUI.Base.Modal})

    {:ok, document} = Component.fetch(:button)
    invalid = put_in(document.styled_api.attrs, [])

    assert {:error, {:metadata_mismatch, :button, %{key: :styled_attrs}}} =
             Component.validate(invalid)
  end

  test "validates behavior command and event names" do
    assert {:ok, document} = Component.fetch(:modal)
    assert Enum.map(document.commands, & &1.name) == ["open", "close", "toggle"]
    assert Enum.map(document.events, & &1.name) == ["fl:modal:change"]

    invalid = put_in(document.commands, [])

    assert {:error, {:metadata_mismatch, :modal, %{key: :behavior}}} =
             Component.validate(invalid)
  end

  test "styled function docs contain only the summary, registry delta, and canonical link" do
    entry = FlintUI.Registry.get(:button)
    expected = FlintUI.Docs.styled_doc(entry)

    assert [function] = FlintUI.Docs.functions(FlintUI.Styled, only: [:button])
    assert String.starts_with?(function.doc, expected)
    assert expected =~ "Renders a button that performs an action"
    assert expected =~ "presentational props, content shortcuts, and slots"
    assert expected =~ "`FlintUI.Base.Button`"
    refute expected =~ "`:variant`"
  end

  test "fetch! raises a useful error for an invalid document" do
    assert_raise ArgumentError, ~r/invalid documentation for :missing/, fn ->
      Component.fetch!(:missing)
    end
  end

  test "new accepts a registry entry" do
    assert %Entry{} = entry = FlintUI.Registry.get(:button)
    assert {:ok, %{id: :button}} = Component.new(entry)
  end
end
