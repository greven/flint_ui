defmodule FlintUIDocs.ComponentsTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.Components

  test "only the pilot component is enabled" do
    assert Components.enabled() == [:button]
    assert Enum.map(Components.all(), & &1.id) == [:button]
    assert Components.enabled?(:button)
    refute Components.enabled?(:modal)
  end

  test "fetches enabled documents by identity and exact route" do
    assert {:ok, %{id: :button}} = Components.fetch(:button)
    assert {:ok, %{id: :button}} = Components.fetch_by_route("/docs/components/button")
    assert %{id: :button} = Components.fetch_by_route!("/docs/components/button")

    assert {:error, {:unknown_component, :modal}} = Components.fetch(:modal)

    assert {:error, {:unknown_component_route, "/docs/components/modal"}} =
             Components.fetch_by_route("/docs/components/modal")
  end
end
