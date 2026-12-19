defmodule FlintUI.Base.ToggleGroup do
  @moduledoc """
  Collects one or several toggled options into a single control.

      <.toggle_group label="Alignment" value="left">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
        <:toggle value="right" label="Right" />
      </.toggle_group>

  A toggle group is a selection control: the options share one `value`, one
  tab stop, and one form field. Use it for a compact segmented row. It is not a
  generic layout container; [group](/components/group) remains the structural
  component for mixed or unrelated controls.

  Set `multiple` to press several options independently. Single mode
  renders a `radiogroup` with `radio` options; multiple mode renders a group of
  pressed buttons with `aria-pressed`. The `value` is a single value in single
  mode and a list in multiple mode.

  The group is not a toolbar. It can sit inside a toolbar, or a toolbar made
  only of toggles can use it, but it does not own a toolbar role. Add
  [separator](/components/separator) between distinct control groups, never
  between the options of one group.

  With a `name`, the group submits its selection with the form. Single mode
  submits one value under `name`; multiple mode submits a list under `name[]`.
  A group without a `name` is a client-only selection control and relies on
  `on_change` to tell the server.

  ## Options

  Each `:toggle` slot takes `value`, `label`, `icon`, `aria_label`, `disabled`,
  and `class`. The inner block, when present, replaces `label`. Use `aria_label`
  for an icon-only option.

  ## Accessibility

  Single mode exposes `role="radiogroup"` on the root and `role="radio"` with
  `aria-checked` on every option. Multiple mode exposes `aria-pressed` on each
  button and adds `role="group"` when `label` names the group. Give the group a
  `label`, or an `aria-label` through the global attributes when the surrounding
  markup already provides one.

  The root is one tab stop. The selected option, or the first enabled option
  when nothing is selected, carries `tabindex="0"`; the others carry `-1`. A
  disabled group disables every option and leaves the tab order. A disabled
  option alone is skipped by the arrow keys.

  Use [radio_group](/components/radio_group) when each choice needs a native
  label, description, or field errors. Use [tabs](/components/tabs) when the
  control switches panels or views.

  ## Keyboard

  - `Tab` - moves focus into and out of the group.
  - `Arrow keys` - move focus to the next or previous enabled option on the
    orientation axis. Single mode also selects the focused option; multiple
    mode only moves focus.
  - `Home` / `End` - move focus to the first or last enabled option. Single mode
    also selects it.
  - `Space` / `Enter` - presses the focused option.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :toggle_group,
      type: :action,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Unique component DOM id. Generated when `id` is omitted."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.ToggleGroup",
          description: "The JS hook that powers roving focus and form inputs."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "toggle_group",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the root element."
        },
        %Meta.PartAttr{
          name: "[data-multiple]",
          value: "boolean",
          description: "Present when several options can be selected."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The selected value in single mode, omitted while nothing is selected."
        },
        %Meta.PartAttr{
          name: "[data-values]",
          value: "JSON array",
          description: "The selected values in multiple mode."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("horizontal" | "vertical"),
          description: "The arrow-key axis and layout direction."
        },
        %Meta.PartAttr{
          name: "[data-loop]",
          value: ~s("true" | "false"),
          description: "Whether arrow-key navigation wraps at the ends."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the whole group is disabled."
        },
        %Meta.PartAttr{
          name: "[data-on-change]",
          value: "string",
          description: "The server event pushed on a user change."
        },
        %Meta.PartAttr{
          name: "[data-name]",
          value: "string",
          description: "The form parameter name, with a `[]` suffix in multiple mode."
        },
        %Meta.PartAttr{
          name: "[data-form]",
          value: "string",
          description: "The form id forwarded to the hidden inputs."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("radiogroup" | "group"),
          description:
            "`radiogroup` in single mode; `group` in multiple mode when `label` is set."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name, present when `label` is set."
        }
      ],
      item: [
        %Meta.PartAttr{
          name: "type",
          value: "button",
          description: "The option is always a button."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "item",
          description: "Identifies the option button."
        },
        %Meta.PartAttr{
          name: "[data-toggle-group-item]",
          value: "boolean",
          description: "The marker the hook uses to find the options."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The option value."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("on" | "off"),
          description: "The pressed state, for styling."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the whole group or this option is disabled."
        },
        %Meta.PartAttr{
          name: "role",
          value: "radio",
          description: "The option role in single mode."
        },
        %Meta.PartAttr{
          name: "aria-checked",
          value: ~s("true" | "false"),
          description: "The selected state in single mode."
        },
        %Meta.PartAttr{
          name: "aria-pressed",
          value: ~s("true" | "false"),
          description: "The pressed state in multiple mode."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: ~s("0" | "-1"),
          description: "Roving tab stop: `0` for the focusable option, `-1` for the rest."
        },
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description: "Disables the option."
        }
      ],
      input: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "input",
          description: "Identifies a hidden form mirror."
        },
        %Meta.PartAttr{
          name: "[data-toggle-group-input]",
          value: "boolean",
          description: "Marks the hidden inputs the hook keeps in sync."
        },
        %Meta.PartAttr{
          name: "type",
          value: "hidden",
          description: "The hidden form mirror."
        },
        %Meta.PartAttr{
          name: "name",
          value: "string",
          description: "The group name; multiple mode appends `[]`."
        },
        %Meta.PartAttr{
          name: "value",
          value: "string",
          description: "One selected value."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus into and out of the group. The group is one tab stop."
      },
      %Meta.Keyboard{
        keys: "Arrow keys",
        description:
          "Move focus to the next or previous enabled option on the orientation axis. Single mode also selects the focused option."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description:
          "Move focus to the first or last enabled option. Single mode also selects it."
      },
      %Meta.Keyboard{keys: "Space / Enter", description: "Presses the focused option."}
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "set",
        doc:
          "Sets the selected value or values. Rejects disabled groups and unknown or disabled options.",
        payload:
          "`value` string for single groups or `values` list of strings for multiple groups.",
        result: "`value` scalar for single groups or list for multiple groups."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:toggle-group:change",
        source: :client,
        doc:
          "Dispatched on the root after a user change. The detail is a map with `id`, `value`, and `previous`; `value` is a string in single mode and a list in multiple mode."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "on",
        description: "The option is selected.",
        selector: ~s([data-element="toggle_group"] [data-part="item"][data-state="on"])
      },
      %Meta.State{
        name: "off",
        description: "The option is not selected.",
        selector: ~s([data-element="toggle_group"] [data-part="item"][data-state="off"])
      },
      %Meta.State{
        name: "disabled",
        description: "The whole group is disabled.",
        selector: ~s([data-element="toggle_group"][data-disabled])
      },
      %Meta.State{
        name: "item-disabled",
        description: "One option is disabled.",
        selector: ~s([data-element="toggle_group"] [data-part="item"][data-disabled])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    items = Map.get(assigns, :toggle, []) || []
    multiple = Map.get(assigns, :multiple, false)
    values = selected_values(assigns)
    selected = MapSet.new(values)
    focus_value = focus_value(items, values, Map.get(assigns, :disabled, false))
    name = Map.get(assigns, :name)
    form_name = group_name(name, multiple)
    rest = Map.get(assigns, :rest, %{})
    form = rest_attr(rest, :form)

    %{
      root: %{
        "id" => Map.get(assigns, :id) || FlintUI.API.use_id("fl-toggle-group"),
        "phx-hook" => "FlintUI.ToggleGroup",
        "data-element" => "toggle_group",
        "data-part" => "root",
        "data-multiple" => multiple,
        "data-value" => if(not multiple, do: List.first(values)),
        "data-values" => if(multiple, do: JSON.encode!(values)),
        "data-orientation" => Map.get(assigns, :orientation, "horizontal"),
        "data-loop" => to_string(Map.get(assigns, :loop, true)),
        "data-disabled" => Map.get(assigns, :disabled, false),
        "data-on-change" => Map.get(assigns, :on_change),
        "data-name" => form_name,
        "data-form" => form,
        "role" => root_role(multiple, Map.get(assigns, :label)),
        "aria-label" => Map.get(assigns, :label)
      },
      item:
        Map.new(items, fn item ->
          value = to_string(item.value)

          {value, item_attrs(assigns, item, value, selected, focus_value, multiple)}
        end),
      input: %{"data-part" => "input", "data-toggle-group-input" => true, "type" => "hidden"}
    }
  end

  defp item_attrs(assigns, item, value, selected, focus_value, multiple) do
    on? = MapSet.member?(selected, value)
    disabled = Map.get(assigns, :disabled, false) or Map.get(item, :disabled, false)

    %{
      "data-part" => "item",
      "data-toggle-group-item" => true,
      "data-value" => value,
      "data-state" => if(on?, do: "on", else: "off"),
      "data-disabled" => disabled,
      "role" => if(not multiple, do: "radio"),
      "aria-checked" => if(not multiple, do: to_string(on?)),
      "aria-pressed" => if(multiple, do: to_string(on?)),
      "aria-label" => Map.get(item, :aria_label),
      "tabindex" => if(value == focus_value, do: "0", else: "-1"),
      "disabled" => disabled,
      "class" => Map.get(item, :class)
    }
  end

  defp focus_value(_items, _values, true), do: nil

  defp focus_value(items, values, false) do
    selected = MapSet.new(values)

    items
    |> Enum.filter(&(not Map.get(&1, :disabled, false)))
    |> Enum.find(fn item -> MapSet.member?(selected, to_string(item.value)) end)
    |> case do
      nil -> items |> Enum.find(&(not Map.get(&1, :disabled, false)))
      item -> item
    end
    |> case do
      nil -> nil
      item -> to_string(item.value)
    end
  end

  defp root_role(false, _label), do: "radiogroup"
  defp root_role(true, label) when is_binary(label) and label != "", do: "group"
  defp root_role(true, _label), do: nil

  defp selected_values(assigns) do
    if Map.get(assigns, :multiple, false) do
      assigns
      |> Map.get(:value)
      |> List.wrap()
      |> Enum.reject(&is_nil/1)
      |> Enum.map(&to_string/1)
    else
      case Map.get(assigns, :value) do
        values when is_list(values) -> values |> List.wrap() |> List.first() |> single_value()
        nil -> []
        "" -> []
        value -> [to_string(value)]
      end
    end
  end

  defp single_value(nil), do: []
  defp single_value(""), do: []
  defp single_value(value), do: [to_string(value)]

  defp group_name(nil, _multiple), do: nil

  defp group_name(name, true) do
    name = to_string(name)

    if String.ends_with?(name, "[]"), do: name, else: name <> "[]"
  end

  defp group_name(name, false), do: to_string(name)

  defp rest_attr(rest, key) when is_map(rest) do
    Map.get(rest, key) || Map.get(rest, to_string(key))
  end

  defp rest_attr(_rest, _key), do: nil

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  # The styled wrapper puts its presentational hooks on the root and the
  # nested option buttons. These connectors are internal.
  attr :root_attrs, :map, default: %{}, doc: false

  attr :item_attrs, :map, default: %{}, doc: false

  attr :item_style, :string, default: nil, doc: false

  attr :id, :any,
    default: nil,
    doc: "Unique component DOM id. Generated when omitted."

  attr :label, :string,
    default: nil,
    doc: "An accessible name for the group, applied as `aria-label`."

  attr :value, :any,
    default: nil,
    doc: "The selected value in single mode, or the selected values list in multiple mode."

  attr :name, :any,
    default: nil,
    doc:
      "The form parameter name. Single mode submits one value; multiple mode appends `[]` and submits a list."

  attr :multiple, :boolean,
    default: false,
    doc: "Whether several options can be selected independently."

  attr :orientation, :string,
    default: "horizontal",
    values: ~w(horizontal vertical),
    doc: "The layout direction and the arrow-key axis."

  attr :loop, :boolean,
    default: true,
    doc: "Whether arrow-key navigation wraps at the ends."

  attr :disabled, :boolean,
    default: false,
    doc: "Whether the whole group is disabled."

  attr :on_change, :string,
    default: nil,
    doc:
      "The server event pushed when the user changes the selection. It receives a map with the component's `id` and the new `value`."

  attr :class, :any, default: nil, doc: "Additional classes for the group root."

  attr :rest, :global,
    include: ~w(form),
    doc:
      "Additional HTML and LiveView attributes, rendered on the group root. A `form` attribute is forwarded to the hidden inputs."

  slot :toggle,
    required: true,
    doc: "One option. The inner block, when present, replaces the default label content." do
    attr :value, :any,
      required: true,
      doc: "The value submitted while this option is selected."

    attr :label, :string, doc: "The option label."

    attr :icon, :string,
      doc:
        "An icon name rendered before the label. The icon is decorative; use `aria_label` when the option has no text."

    attr :aria_label, :string,
      doc: "An accessible name for the option, useful for icon-only options."

    attr :disabled, :boolean, doc: "Whether this option alone is disabled."

    attr :class, :any, doc: "Additional classes for this option's button."
  end

  @impl true
  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div
      {@root_rest}
      {@flint_parts[:root]}
      {@root_attrs}
      class={@class}
    >
      <button
        :for={item <- @toggle}
        {@item_attrs}
        {@flint_parts[:item][to_string(item.value)]}
        {@item_style_attrs}
        type="button"
      >
        <FlintUI.icon :if={Map.get(item, :icon)} name={Map.get(item, :icon)} />
        {if Map.get(item, :inner_block), do: render_slot(item), else: Map.get(item, :label)}
      </button>

      <input
        :if={@form_name && !@multiple}
        {@flint_parts[:input]}
        name={@form_name}
        value={List.first(@selected_values) || ""}
        disabled={@disabled}
        form={@form}
      />

      <input
        :for={value <- @selected_values}
        :if={@form_name && @multiple}
        {@flint_parts[:input]}
        name={@form_name}
        value={value}
        disabled={@disabled}
        form={@form}
      />
    </div>
    """
  end

  defp prepare(assigns) do
    multiple = Map.get(assigns, :multiple, false)
    rest = Map.get(assigns, :rest, %{})

    assign(assigns,
      multiple: multiple,
      selected_values: selected_values(assigns),
      form_name: group_name(Map.get(assigns, :name), multiple),
      form: rest_attr(rest, :form),
      disabled: Map.get(assigns, :disabled, false),
      item_attrs: Map.get(assigns, :item_attrs, %{}),
      item_style_attrs:
        case Map.get(assigns, :item_style) do
          nil -> %{}
          "" -> %{}
          style -> %{"style" => style}
        end,
      root_attrs: Map.get(assigns, :root_attrs, %{}),
      root_rest: Map.drop(rest, [:form, "form"])
    )
  end

  ## JS Helpers

  @doc """
  Sets the selection of a toggle group from a `Phoenix.LiveView.JS` command or
  a LiveView socket.

  Pass a single value for a single group or a list of values for a multiple
  group. The command rejects disabled groups and option values that are not
  rendered or are disabled.
  """
  def set_toggle_group(target \\ %JS{}, id, value)

  def set_toggle_group(target, id, value) when is_binary(value) do
    FlintUI.Command.dispatch(target, :toggle_group, id, :set, %{value: value})
  end

  def set_toggle_group(target, id, values) when is_list(values) do
    FlintUI.Command.dispatch(target, :toggle_group, id, :set, %{values: values})
  end
end
