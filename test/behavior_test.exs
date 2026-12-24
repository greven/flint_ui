defmodule FlintUI.BehaviorTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO
  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{Base, Behavior, TestDOM}
  alias FlintUI.Base.Modal
  alias FlintUI.Meta
  alias Phoenix.LiveView.JS

  @contracts_path Path.expand("../assets/src/contracts.gen.ts", __DIR__)

  test "the schema is the single declaration of the modal contract" do
    schema = Modal.behavior()

    assert schema.component == :modal
    assert schema.hook == "FlintUI.Modal"
    assert Enum.map(schema.commands, & &1.name) == [:open, :close, :toggle]

    assert Enum.map(schema.commands, & &1.helper) == [
             :open_modal,
             :close_modal,
             :toggle_modal
           ]

    assert Enum.map(schema.events, & &1.name) == ["fl:modal:change"]
    assert Enum.map(schema.server_callbacks, & &1.attr) == [:on_open, :on_close, :on_toggle]
  end

  test "metadata callbacks derive from the schema" do
    assert [
             %Meta.Command{
               name: "open",
               doc: "Opens the modal.",
               result: "`open` boolean state."
             },
             %Meta.Command{name: "close", doc: "Closes the modal."},
             %Meta.Command{name: "toggle", doc: "Toggles the modal."}
           ] = Modal.commands()

    assert [%Meta.Event{name: "fl:modal:change", source: :client}] = Modal.events()
  end

  test "command helpers derive from the schema and are exported by FlintUI.Base" do
    assert Behavior.command_helpers(Modal) == [:open_modal, :close_modal, :toggle_modal]
    assert Behavior.command_helpers_for(:modal) == [:open_modal, :close_modal, :toggle_modal]

    for {name, arity} <- [
          open_modal: 1,
          open_modal: 2,
          close_modal: 1,
          close_modal: 2,
          toggle_modal: 1,
          toggle_modal: 2
        ] do
      assert function_exported?(Base, name, arity)
    end
  end

  test "generated helpers dispatch the shared command envelope" do
    assert ["dispatch", op] = hd(Base.open_modal("invite").ops)
    assert op.event == "fl:command"
    assert op.to == "#invite"
    assert op.detail["component"] == "modal"
    assert op.detail["command"] == "open"
    assert op.detail["source"] == "client"

    assert ["dispatch", op] = hd(Base.toggle_modal(%JS{}, "invite").ops)
    assert op.detail["command"] == "toggle"
  end

  test "build_attrs emits the declared hook name and server callback attributes" do
    html =
      render_component(&Base.modal/1, %{
        id: "invite",
        on_open: "opened",
        on_close: "closed",
        on_toggle: "toggled"
      })

    document = TestDOM.parse(html)
    root = ~s([data-element="modal"])

    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Modal"
    assert TestDOM.attr(document, root, "data-on-open") == "opened"
    assert TestDOM.attr(document, root, "data-on-close") == "closed"
    assert TestDOM.attr(document, root, "data-on-toggle") == "toggled"

    document = render_component(&Base.modal/1, %{id: "invite"}) |> TestDOM.parse()

    assert TestDOM.attr(document, root, "data-on-open") == nil
    assert TestDOM.attr(document, root, "data-on-close") == nil
    assert TestDOM.attr(document, root, "data-on-toggle") == nil
  end

  test "components without a behavior declaration have no contract" do
    assert Behavior.schema(FlintUI.Base.Button) == nil
    assert Behavior.command_helpers(FlintUI.Base.Button) == []
    assert Behavior.command_helpers_for(:button) == []
  end

  test "a declared helper must be defined by the module" do
    assert_raise CompileError, ~r/declares the helper `open_bad`/, fn ->
      capture_io(:stderr, fn ->
        Code.compile_string("""
        defmodule FlintUI.BehaviorTest.MissingHelper do
          use FlintUI.Behavior,
            hook: "FlintUI.MissingHelper",
            commands: [open: [doc: "Opens.", generate: false, helper: :open_bad]]
        end
        """)
      end)
    end
  end

  test "generate: false keeps the helper hand-written but declared" do
    capture_io(:stderr, fn ->
      Code.compile_string("""
      defmodule FlintUI.BehaviorTest.HandWritten do
        use FlintUI.Behavior,
          hook: "FlintUI.HandWritten",
          commands: [scroll: [doc: "Scrolls.", helper: :scroll_to, generate: false]]

        def scroll_to(id, target), do: {id, target}
      end
      """)
    end)

    assert Behavior.command_helpers(FlintUI.BehaviorTest.HandWritten) == [:scroll_to]
  end

  test "contracts.gen.ts is pinned to the behavior schemas" do
    assert File.read!(@contracts_path) == Behavior.contracts_ts()
  end
end
