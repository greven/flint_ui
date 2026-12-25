defmodule FlintUIDocsWeb.Enhancement.Components.Button do
  @moduledoc false

  use FlintUIDocsWeb, :html
  use FlintUIDocsWeb.Enhancement.Components, component: :button

  example("button-basic", :basic, controls: [:variant, :color, :size, :radius, :pill])
  example("button-actions-and-links", :actions_and_links, controls: [:disabled])
  example("button-pending-save", :pending_save)

  example("button-slots-and-triggers", :slots_and_triggers,
    controls: [:trigger],
    initial: %{trigger: true}
  )

  def init(:basic), do: %{}
  def init(:actions_and_links), do: %{}
  def init(:pending_save), do: %{loading: false}
  def init(:slots_and_triggers), do: %{}

  def render(:basic, assigns) do
    ~H"""
    <div
      class="docs-enhancement-preview fl-cluster fl-items-center fl-gap-md"
      data-demo="button-basic"
    >
      <.button
        id="button-basic-demo"
        variant={@props.variant}
        color={@props.color}
        size={@props.size}
        radius={@props.radius}
        pill={@props.pill}
      >
        Save
      </.button>
      <.button
        id="button-basic-icon-demo"
        icon="lucide-plus"
        variant={@props.variant}
        color={@props.color}
        size={@props.size}
        radius={@props.radius}
        pill={@props.pill}
      >
        New item
      </.button>
    </div>
    """
  end

  def render(:actions_and_links, assigns) do
    ~H"""
    <div
      class="docs-enhancement-preview fl-cluster fl-items-center fl-gap-md"
      data-demo="button-actions-and-links"
    >
      <.button id="button-actions-save-demo" disabled={@props.disabled}>
        Save
      </.button>
      <.button
        id="button-actions-link-demo"
        href="#example-button-actions-and-links"
        disabled={@props.disabled}
      >
        Settings
      </.button>
    </div>
    """
  end

  def render(:pending_save, assigns) do
    ~H"""
    <div
      class="docs-enhancement-preview fl-cluster fl-items-center fl-gap-md"
      data-demo="button-pending-save"
    >
      <.button
        id="button-pending-save-demo"
        loading={@state.loading}
        phx-click="enhancement"
        phx-value-example_id="button-pending-save"
        phx-value-action="save"
      >
        Save
      </.button>
      <span id="button-pending-save-status" role="status">
        {if @state.loading, do: "Saving…", else: ""}
      </span>
      <.button
        id="button-pending-save-toggle"
        variant="outline"
        size="sm"
        phx-click="enhancement"
        phx-value-example_id="button-pending-save"
        phx-value-action="toggle"
      >
        {if @state.loading, do: "Mark complete", else: "Simulate saving"}
      </.button>
    </div>
    """
  end

  def render(:slots_and_triggers, assigns) do
    ~H"""
    <div
      class="docs-enhancement-preview fl-cluster fl-items-center fl-gap-md"
      data-demo="button-slots-and-triggers"
    >
      <.button id="button-slots-leading-demo">
        <:leading><.icon name="lucide-plus" /></:leading>
        New item
      </.button>
      <.button id="button-slots-trigger-demo" trigger={@props.trigger}>
        Filters
      </.button>
    </div>
    """
  end

  def handle_event(:pending_save, "save", _params, %{loading: false} = state),
    do: {:ok, %{state | loading: true}}

  def handle_event(:pending_save, "save", _params, %{loading: true}),
    do: :error

  def handle_event(:pending_save, "toggle", _params, state),
    do: {:ok, %{state | loading: not state.loading}}

  def handle_event(_example, _action, _params, _state), do: :error

  def code(:basic, props) do
    attrs = button_attrs(props)

    """
    <.button#{attrs}>Save</.button>
    <.button icon="lucide-plus"#{attrs}>New item</.button>
    """
  end

  def code(:slots_and_triggers, props) do
    trigger = if props.trigger, do: " trigger", else: ""

    """
    <.button>
      <:leading><.icon name="lucide-plus" /></:leading>
      New item
    </.button>
    <.button#{trigger}>Filters</.button>
    """
  end

  def code(_example, _props), do: nil

  defp button_attrs(props) do
    [
      optional_attr("variant", props.variant, "surface"),
      optional_attr("color", props.color, "neutral"),
      optional_attr("size", props.size, "md"),
      optional_attr("radius", props.radius, "md"),
      optional_flag("pill", props.pill)
    ]
    |> Enum.join()
  end

  defp optional_attr(_key, value, default) when value == default, do: ""
  defp optional_attr(key, value, _default), do: ~s( #{key}="#{value}")
  defp optional_flag(_key, value) when value in [false, nil], do: ""
  defp optional_flag(key, true), do: " #{key}"
end
