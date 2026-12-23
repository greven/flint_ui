defmodule FlintUI.Base.TabsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Account sections">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def vertical(assigns) do
      ~H"""
      <.tabs
        id="account"
        value="profile"
        label="Sections"
        orientation="vertical"
        activation_mode="manual"
        loop={false}
      >
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def disabled_tab(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing" disabled>Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def focusable_panel(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections">
        <:tab value="profile">Profile</:tab>
        <:panel value="profile" focusable>Profile content</:panel>
      </.tabs>
      """
    end

    def findable(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections" findable>
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def with_on_change(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections" on_change="tab_changed">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def custom_trigger(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections">
        <:tab :let={attrs} value="profile" custom>
          <button type="button" {attrs}>Profile</button>
        </:tab>
        <:tab :let={attrs} value="billing" custom>
          <button type="button" {attrs}>Billing</button>
        </:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def slot_classes(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections">
        <:tab value="profile" class="tab-extra">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile" class="panel-extra">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def overflow(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections" scrollable fadable>
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def disabled_all(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Sections" disabled>
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  defp tab_sel(value), do: ~s([data-part="tab"][data-value="#{value}"])
  defp panel_sel(value), do: ~s([data-part="panel"][data-value="#{value}"])

  test "renders the root with the tabs hook and data attributes" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="tabs"])

    assert TestDOM.attr(document, root, "id") == "account"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Tabs"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-value") == "profile"
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, root, "data-activation") == "automatic"
    assert TestDOM.attr(document, root, "data-loop") == "true"
  end

  test "renders the tablist with the correct role and accessible name" do
    document = render(&TestComponent.default/1)
    tablist = ~s([data-part="tablist"])

    assert TestDOM.attr(document, tablist, "role") == "tablist"
    assert TestDOM.attr(document, tablist, "aria-orientation") == "horizontal"
    assert TestDOM.attr(document, tablist, "aria-label") == "Account sections"
  end

  test "wires tabs with ARIA attributes and roving tabindex" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, tab_sel("profile"), "role") == "tab"
    assert TestDOM.attr(document, tab_sel("profile"), "id") == "account-tab-profile"
    assert TestDOM.attr(document, tab_sel("profile"), "aria-selected") == "true"
    assert TestDOM.attr(document, tab_sel("profile"), "aria-controls") == "account-panel-profile"
    assert TestDOM.attr(document, tab_sel("profile"), "tabindex") == "0"
    assert TestDOM.attr(document, tab_sel("profile"), "data-state") == "active"

    assert TestDOM.attr(document, tab_sel("billing"), "aria-selected") == "false"
    assert TestDOM.attr(document, tab_sel("billing"), "tabindex") == "-1"
    assert TestDOM.attr(document, tab_sel("billing"), "data-state") == "inactive"
  end

  test "wires panels with ARIA attributes and visibility state" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, panel_sel("profile"), "role") == "tabpanel"
    assert TestDOM.attr(document, panel_sel("profile"), "id") == "account-panel-profile"

    assert TestDOM.attr(document, panel_sel("profile"), "aria-labelledby") ==
             "account-tab-profile"

    assert TestDOM.attr(document, panel_sel("profile"), "data-state") == "active"
    assert TestDOM.attr(document, panel_sel("profile"), "hidden") == nil

    assert TestDOM.attr(document, panel_sel("billing"), "data-state") == "inactive"
    assert TestDOM.attr(document, panel_sel("billing"), "hidden") == ""
  end

  test "marks a disabled tab" do
    document = render(&TestComponent.disabled_tab/1)

    assert TestDOM.attr(document, tab_sel("billing"), "disabled") == ""
    assert TestDOM.attr(document, tab_sel("billing"), "data-disabled") == ""
    assert TestDOM.attr(document, tab_sel("billing"), "aria-disabled") == "true"
    assert TestDOM.attr(document, tab_sel("billing"), "tabindex") == "-1"
  end

  test "panels are not focusable by default; focusable panel receives tabindex 0" do
    document = render(&TestComponent.default/1)
    assert TestDOM.attr(document, panel_sel("profile"), "tabindex") == nil

    document = render(&TestComponent.focusable_panel/1)
    assert TestDOM.attr(document, panel_sel("profile"), "tabindex") == "0"
  end

  test "uses hidden=until-found for findable inactive panels" do
    document = render(&TestComponent.findable/1)

    assert TestDOM.attr(document, panel_sel("profile"), "hidden") == nil
    assert TestDOM.attr(document, panel_sel("billing"), "hidden") == "until-found"
  end

  test "maps orientation, activation_mode, loop, and on_change to data hooks" do
    document = render(&TestComponent.vertical/1)
    root = ~s([data-element="tabs"])

    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "data-activation") == "manual"
    assert TestDOM.attr(document, root, "data-loop") == "false"

    document = render(&TestComponent.with_on_change/1)
    assert TestDOM.attr(document, root, "data-on-change") == "tab_changed"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.vertical/1, []},
      {&TestComponent.disabled_tab/1, []},
      {&TestComponent.focusable_panel/1, []},
      {&TestComponent.findable/1, []},
      {&TestComponent.with_on_change/1, []},
      {&TestComponent.custom_trigger/1, []},
      {&TestComponent.slot_classes/1, ["class"]},
      {&TestComponent.overflow/1, []},
      {&TestComponent.disabled_all/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Tabs, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    tabs = FlintUI.Base.Tabs

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(tabs, default, "active")
    PartsContract.assert_state(tabs, default, "inactive")
    PartsContract.assert_state(tabs, default, "disabled", false)
    PartsContract.assert_state(tabs, default, "fade-start", false)
    PartsContract.assert_state(tabs, default, "fade-end", false)

    disabled_tab = render(&TestComponent.disabled_tab/1)
    PartsContract.assert_state(tabs, disabled_tab, "disabled")
    PartsContract.assert_state(tabs, disabled_tab, "active")
    PartsContract.assert_state(tabs, disabled_tab, "inactive")

    custom_trigger = render(&TestComponent.custom_trigger/1)
    PartsContract.assert_state(tabs, custom_trigger, "active")
    PartsContract.assert_state(tabs, custom_trigger, "inactive")
    PartsContract.assert_state(tabs, custom_trigger, "disabled", false)

    # fade-start/fade-end are set by the hook while scrolling, not on the server.
    overflow = render(&TestComponent.overflow/1)
    PartsContract.assert_state(tabs, overflow, "fade-start", false)
    PartsContract.assert_state(tabs, overflow, "fade-end", false)
  end
end
