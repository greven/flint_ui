defmodule FlintUIDocsWeb.Enhancement.ComponentsTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.ComponentExamples
  alias FlintUIDocsWeb.Enhancement.Components
  alias FlintUIDocsWeb.Enhancement.Components.Button

  setup do
    {:ok, document} = FlintUI.Docs.Component.fetch(:button)
    {:ok, document: document}
  end

  test "component modules follow the naming convention and declare local examples" do
    assert Components.registry(:button) == Button
    assert Components.registry(:modal) == nil
    assert Button.component() == :button

    assert Enum.map(Button.examples(), &{&1.id, &1.key}) == [
             {"button-basic", :basic},
             {"button-actions-and-links", :actions_and_links},
             {"button-pending-save", :pending_save},
             {"button-slots-and-triggers", :slots_and_triggers}
           ]

    basic = Enum.find(Button.examples(), &(&1.id == "button-basic"))
    assert basic.controls == [:variant, :color, :size, :radius, :pill]

    slots = Enum.find(Button.examples(), &(&1.id == "button-slots-and-triggers"))
    assert slots.controls == [:trigger]
    assert slots.initial == %{trigger: true}
  end

  test "lookup returns the component module and example spec" do
    assert %{module: Button, spec: %{key: :pending_save}} =
             Components.get(:button, "button-pending-save")

    assert %{module: Button, spec: %{key: :basic}} =
             Components.get(:button, "button-basic")

    assert Components.get(:button, "button-icon-only") == nil
  end

  test "init resolves metadata props and custom example state", %{document: document} do
    state = Components.init(document)

    assert state["button-pending-save"] == %{props: %{}, state: %{loading: false}}
    assert state["button-basic"].state == %{}

    assert state["button-actions-and-links"] == %{props: %{disabled: false}, state: %{}}

    assert state["button-slots-and-triggers"] == %{props: %{trigger: true}, state: %{}}

    assert state["button-basic"].props == %{
             variant: "surface",
             color: "neutral",
             size: "md",
             radius: "md",
             pill: false
           }
  end

  test "the convention and all default example renders validate" do
    assert :ok = Components.validate()
    assert :ok = Components.validate_module(Button)
  end

  test "dynamic snippets match the canonical fences with their initial props", %{
    document: document
  } do
    state = Components.init(document)

    codes =
      Map.new(Button.examples(), fn spec ->
        {spec.id, Components.code(Button, spec, state[spec.id].props)}
      end)
      |> Map.reject(fn {_id, code} -> is_nil(code) end)

    assert codes |> Map.keys() |> Enum.sort() == [
             "button-basic",
             "button-slots-and-triggers"
           ]

    Enum.each(codes, fn {id, code} ->
      assert String.trim(code) == canonical_code(document, id)
    end)
  end

  test "an unknown canonical example is rejected" do
    specs = [%{id: "button-missing", key: :missing, controls: [], initial: %{}}]

    assert {:error, {:unknown_example, :button, "button-missing"}} =
             Components.validate_specs(:button, specs)
  end

  test "duplicate example IDs and local keys are rejected" do
    basic = %{id: "button-basic", key: :basic, controls: [], initial: %{}}

    assert {:error, {:duplicate_example_ids, :button, ["button-basic"]}} =
             Components.validate_specs(:button, [basic, basic])

    pending = %{basic | id: "button-pending-save"}

    assert {:error, {:duplicate_example_keys, :button, [:basic]}} =
             Components.validate_specs(:button, [basic, pending])
  end

  test "a module without the component contract is rejected" do
    assert {:error, {:invalid_enhancement, FlintUIDocsWeb.ComponentReference}} =
             Components.validate_module(FlintUIDocsWeb.ComponentReference)
  end

  defp canonical_code(document, example_id) do
    block =
      Enum.find(ComponentExamples.blocks(document), fn block ->
        block.type == :example and block.id == example_id
      end)

    block.html
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("pre code")
    |> LazyHTML.text()
    |> String.trim()
  end
end
