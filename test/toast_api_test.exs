defmodule FlintUI.ToastAPITest do
  use ExUnit.Case, async: true

  alias FlintUI.Toast

  defp socket do
    %Phoenix.LiveView.Socket{
      assigns: %{flash: %{}, __changed__: %{}},
      private: %{live_temp: %{}}
    }
  end

  defp conn do
    Plug.Test.conn(:get, "/")
    |> Plug.Conn.assign(:flash, %{})
  end

  defp payload(socket, id) do
    socket.assigns.flash
    |> Map.fetch!(Toast.key(id))
    |> JSON.decode!()
  end

  test "puts a versioned JSON payload under the reserved key" do
    socket = Toast.put_toast(socket(), "Saved", id: "saved", intent: :success, title: "Changes")

    assert Map.has_key?(socket.assigns.flash, "flint_toast:saved")
    payload = payload(socket, "saved")

    assert payload["v"] == 1
    assert payload["id"] == "saved"
    assert payload["intent"] == "success"
    assert payload["title"] == "Changes"
    assert payload["message"] == "Saved"
    assert payload["duration"] == "default"
    assert is_integer(payload["seq"])
  end

  test "generated ids always pass validation and render" do
    socket =
      Enum.reduce(1..100, socket(), fn index, socket ->
        Toast.put_toast(socket, "Toast #{index}")
      end)

    ids =
      socket.assigns.flash
      |> Map.keys()
      |> Enum.map(&String.replace_prefix(&1, "flint_toast:", ""))

    assert length(ids) == 100
    assert Enum.all?(ids, &Regex.match?(~r/^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/, &1))
    assert length(Toast.entries(socket.assigns.flash)) == 100
  end

  test "duration 0 is persistent, :default defers to the toaster, and a positive duration is kept" do
    socket =
      socket()
      |> Toast.put_toast("Persistent", id: "persistent", duration: 0)
      |> Toast.put_toast("Default", id: "default", duration: :default)
      |> Toast.put_toast("Timed", id: "timed", duration: 2_500)

    assert payload(socket, "persistent")["duration"] == nil
    assert payload(socket, "default")["duration"] == "default"
    assert payload(socket, "timed")["duration"] == 2_500
  end

  test "actions and on_dismiss are normalized" do
    socket =
      Toast.put_toast(socket(), "Deleted",
        id: "deleted",
        action: %{
          label: "Undo",
          event: :undo,
          params: %{id: 1},
          position: :inline,
          variant: :solid
        },
        on_dismiss: %{event: :dismissed, params: %{source: "toast"}}
      )

    payload = payload(socket, "deleted")
    assert [action] = payload["actions"]
    assert action["label"] == "Undo"
    assert action["event"] == "undo"
    assert action["params"] == %{"id" => 1}
    assert action["position"] == "inline"
    assert action["variant"] == "solid"
    assert action["dismiss"] == true
    assert payload["on_dismiss"]["event"] == "dismissed"
    assert payload["on_dismiss"]["params"] == %{"source" => "toast"}
  end

  test "updating preserves the id and sequence and merges options" do
    first = Toast.put_toast(socket(), "Working", id: "job", intent: :loading, duration: 0)
    seq = payload(first, "job")["seq"]

    updated = Toast.update_toast(first, "job", message: "Done", intent: :success, duration: 4_000)
    payload = payload(updated, "job")

    assert payload["id"] == "job"
    assert payload["seq"] == seq
    assert payload["message"] == "Done"
    assert payload["intent"] == "success"
    assert payload["duration"] == 4_000
  end

  test "updating with a new action replaces the existing actions" do
    first =
      Toast.put_toast(socket(), "Deleted", id: "deleted", action: %{label: "Undo", event: "undo"})

    updated = Toast.update_toast(first, "deleted", action: %{label: "Retry", event: "retry"})

    assert [action] = payload(updated, "deleted")["actions"]
    assert action["label"] == "Retry"
    assert action["event"] == "retry"
  end

  test "updating a missing id creates it" do
    socket = Toast.update_toast(socket(), "late", message: "Arrived")

    assert payload(socket, "late")["message"] == "Arrived"
  end

  test "clear_toast removes one entry and clear_toasts removes all toast entries" do
    socket =
      socket()
      |> Toast.put_toast("One", id: "one")
      |> Toast.put_toast("Two", id: "two")
      |> Phoenix.LiveView.put_flash(:info, "Ordinary")

    cleared = Toast.clear_toast(socket, "one")
    refute Map.has_key?(cleared.assigns.flash, Toast.key("one"))
    assert Map.has_key?(cleared.assigns.flash, Toast.key("two"))
    assert Phoenix.Flash.get(cleared.assigns.flash, :info) == "Ordinary"

    cleared = Toast.clear_toasts(cleared)
    refute Map.has_key?(cleared.assigns.flash, Toast.key("two"))
    assert Phoenix.Flash.get(cleared.assigns.flash, :info) == "Ordinary"
  end

  test "the controller clause uses conn flash" do
    conn = Toast.put_toast(conn(), "Saved", id: "saved", intent: :success)

    assert conn.assigns.flash["flint_toast:saved"]
    assert JSON.decode!(conn.assigns.flash["flint_toast:saved"])["intent"] == "success"

    conn = Toast.clear_toast(conn, "saved")
    refute Map.has_key?(conn.assigns.flash, Toast.key("saved"))
  end

  test "entries maps ordinary flash and toast payloads in order" do
    flash = %{
      "email" => "a@b.c",
      "info" => "Saved",
      Toast.key("b") =>
        encode(%{"id" => "b", "seq" => 2, "intent" => "success", "message" => "B"}),
      Toast.key("a") => encode(%{"id" => "a", "seq" => 1, "intent" => "danger", "message" => "A"})
    }

    entries = Toast.entries(flash)

    assert Enum.map(entries, & &1.id) == ["flash-info", "a", "b"]
    assert Enum.map(entries, & &1.intent) == ["info", "danger", "success"]
    assert Enum.map(entries, & &1.flash_key) == ["info", Toast.key("a"), Toast.key("b")]
  end

  test "entries honors custom flash keys and durations" do
    flash = %{"success" => "Done", "warning" => "Careful", "email" => "a@b.c"}

    entries =
      Toast.entries(flash,
        flash_keys: [:success],
        flash_durations: %{success: 1_000}
      )

    assert [entry] = entries
    assert entry.intent == "success"
    assert entry.duration == 1_000
  end

  test "entries skips malformed and future payloads" do
    flash = %{
      Toast.key("bad") => "not json",
      Toast.key("future") => JSON.encode!(%{"v" => 99, "message" => "Nope"}),
      Toast.key("empty") => JSON.encode!(%{"v" => 1, "id" => "empty"})
    }

    assert Toast.entries(flash) == []
  end

  test "invalid options raise" do
    assert_raise ArgumentError, ~r/invalid toast intent/, fn ->
      Toast.put_toast(socket(), "No", intent: :bogus)
    end

    assert_raise ArgumentError, ~r/invalid toast id/, fn ->
      Toast.put_toast(socket(), "No", id: "not valid!")
    end

    assert_raise ArgumentError, ~r/needs a message or a title/, fn ->
      Toast.put_toast(socket(), nil)
    end

    assert_raise ArgumentError, ~r/only one of/, fn ->
      Toast.put_toast(socket(), "No", action: %{label: "Go", href: "/a", navigate: "/b"})
    end

    assert_raise ArgumentError, ~r/invalid toast action variant/, fn ->
      Toast.put_toast(socket(), "No", action: %{label: "Go", event: "go", variant: :bogus})
    end

    assert_raise ArgumentError, ~r/invalid toast action position/, fn ->
      Toast.put_toast(socket(), "No", action: %{label: "Go", event: "go", position: :middle})
    end
  end

  defp encode(payload) do
    Map.merge(%{"v" => 1, "title" => nil, "duration" => 6_000}, payload) |> JSON.encode!()
  end
end
