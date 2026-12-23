defmodule FlintUI.CommandTest do
  use ExUnit.Case, async: true

  alias FlintUI.Base.{Modal, ScrollArea, Select, Tabs, Toaster, ToggleGroup}
  alias Phoenix.LiveView.Socket

  defp op(js) do
    ["dispatch", op] = hd(js.ops)
    op
  end

  defp pushed_events(socket), do: socket.private.live_temp.push_events

  test "JS helpers dispatch the shared client command envelope" do
    assert op(Select.set_select("status", "active")) == %{
             event: "fl:command",
             to: "#status",
             detail: %{
               "component" => "select",
               "id" => "status",
               "command" => "set",
               "payload" => %{"value" => "active"},
               "source" => "client",
               "notify" => true,
               "force" => false,
               "result_event" => nil,
               "ref" => nil
             }
           }
  end

  test "typed helpers accept a socket and default to server notifications off" do
    socket = Select.set_select(%Socket{}, "status", ["active", "archived"])

    assert [
             [
               "fl:command",
               %{
                 "component" => "select",
                 "id" => "status",
                 "command" => "set",
                 "payload" => %{"values" => ["active", "archived"]},
                 "source" => "server",
                 "notify" => false,
                 "force" => false,
                 "result_event" => nil,
                 "ref" => nil
               }
             ]
           ] = pushed_events(socket)
  end

  test "generic command accepts options for both transports" do
    js =
      FlintUI.command(%Phoenix.LiveView.JS{}, :tabs, "account", :select, %{value: "billing"},
        force: true,
        notify: false,
        on_result: "selected",
        ref: "tabs-1"
      )

    assert %{to: "#account", detail: envelope} = op(js)

    assert envelope["component"] == "tabs"
    assert envelope["command"] == "select"
    assert envelope["payload"] == %{"value" => "billing"}
    assert envelope["source"] == "client"
    assert envelope["notify"] == false
    assert envelope["force"] == true
    assert envelope["result_event"] == "selected"
    assert envelope["ref"] == "tabs-1"

    socket =
      FlintUI.command(%Socket{}, :dropdown, "menu", :close, %{}, dispatch: :before)

    assert [["fl:command", %{"component" => "dropdown", "command" => "close"}, true]] =
             pushed_events(socket)
  end

  test "typed command wrappers map to component slugs and payloads" do
    assert %{detail: %{"component" => "select", "command" => "clear"}} =
             op(Select.clear_select("status"))

    assert %{
             detail: %{
               "component" => "toggle_group",
               "command" => "set",
               "payload" => %{"values" => ["grid"]}
             }
           } = op(ToggleGroup.set_toggle_group("view", ["grid"]))

    assert %{detail: %{"component" => "collapsible", "command" => "open"}} =
             op(FlintUI.Base.open_accordion_item("item-1"))

    assert %{detail: %{"component" => "number", "command" => "replay"}} =
             op(FlintUI.Base.replay_number("revenue"))

    assert %{
             detail: %{
               "component" => "tabs",
               "command" => "select",
               "payload" => %{"value" => "billing"}
             }
           } = op(Tabs.select_tab("account", "billing"))

    assert %{detail: %{"component" => "modal", "command" => "open"}} =
             op(Modal.open_modal("invite"))

    assert %{
             detail: %{
               "component" => "scroll_area",
               "command" => "scroll_to",
               "payload" => %{"behavior" => "smooth", "target" => "bottom"}
             }
           } = op(ScrollArea.scroll_to("panel", :bottom, behavior: :smooth))
  end

  test "toaster JS helpers target templates and the stack while sockets target the toaster root" do
    assert %{to: "[data-toast-template='copied']", detail: envelope} =
             op(Toaster.show_toast("copied"))

    assert envelope["component"] == "toaster"
    assert envelope["command"] == "show"
    assert envelope["payload"] == %{"template" => "copied"}
    assert envelope["id"] == nil

    assert %{
             to: "[data-element='toaster']",
             detail: %{
               "command" => "dismiss",
               "payload" => %{"id" => "t1", "reason" => "closed"}
             }
           } = op(Toaster.close_toast("t1"))

    assert [
             [
               "fl:command",
               %{
                 "component" => "toaster",
                 "id" => "flint-toaster",
                 "command" => "show",
                 "payload" => %{"template" => "copied"}
               }
             ]
           ] = pushed_events(Toaster.show_toast(%Socket{}, "copied"))
  end

  test "rejects invalid command dispatch inputs" do
    assert_raise ArgumentError, fn -> FlintUI.command(:nope, :modal, "id", :open) end
    assert_raise ArgumentError, fn -> FlintUI.command(%Socket{}, :modal, nil, :open) end

    assert_raise ArgumentError, fn ->
      FlintUI.command(%Phoenix.LiveView.JS{}, :modal, nil, :open)
    end

    assert_raise ArgumentError, fn ->
      FlintUI.command(%Phoenix.LiveView.JS{}, :modal, "id", :open, %{}, nope: true)
    end

    assert_raise ArgumentError, fn ->
      FlintUI.command(%Socket{}, :modal, "id", :open, %{}, on_result: "")
    end

    assert_raise ArgumentError, fn ->
      FlintUI.command(%Phoenix.LiveView.JS{}, :modal, "id", :open, %{1 => "x"})
    end
  end

  test "component command metadata is exposed through Docs" do
    names = fn component ->
      component
      |> FlintUI.Docs.commands()
      |> Enum.map(& &1.name)
    end

    assert names.(:modal) == ["open", "close", "toggle"]
    assert Enum.sort(names.(:select)) == ["clear", "close", "open", "set", "toggle"]
    assert names.(:toggle_group) == ["set"]
    assert names.(:collapsible) == ["open", "close", "toggle"]
    assert Enum.all?(FlintUI.Docs.commands(:collapsible), &match?(%FlintUI.Meta.Command{}, &1))
  end
end
