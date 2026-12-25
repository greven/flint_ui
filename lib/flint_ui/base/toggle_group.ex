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
  generic layout container; [group](`FlintUI.Base.Group`) remains the structural
  component for mixed or unrelated controls.

  Set `multiple` to press several options independently. Single mode
  renders a `radiogroup` with `radio` options; multiple mode renders a group of
  pressed buttons with `aria-pressed`. The `value` is a single value in single
  mode and a list in multiple mode.

  The group is not a toolbar. It can sit inside a toolbar, or a toolbar made
  only of toggles can use it, but it does not own a toolbar role. Add
  [separator](`FlintUI.Base.Separator`) between distinct control groups, never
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

  Use [radio_group](`FlintUI.Base.RadioGroup`) when each choice needs a native
  label, description, or field errors. Use [tabs](`FlintUI.Base.Tabs`) when the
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

  use FlintUI.Behavior,
    hook: "FlintUI.ToggleGroup",
    commands: [
      set: [
        doc:
          "Sets the selected value or values. Rejects disabled groups and unknown or disabled options.",
        payload:
          "`value` string for single groups or `values` list of strings for multiple groups.",
        result: "`value` scalar for single groups or list for multiple groups.",
        helper: :set_toggle_group,
        generate: false
      ]
    ],
    events: [
      change: [
        name: "fl:toggle-group:change",
        source: :client,
        doc:
          "Dispatched on the root after a user change. The detail is a map with `id`, `value`, and `previous`,
          `value` is a string in single mode and a list in multiple mode."
      ]
    ],
    server_callbacks: [
      on_change: [payload: [:id, :value]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "Unique component DOM id. Generated when `id` is omitted."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.ToggleGroup",
          doc: "The JS hook that powers roving focus and form inputs."
        },
        %{name: "[data-element]", value: "toggle_group", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-multiple]",
          value: "boolean",
          doc: "Present when several options can be selected."
        },
        %{
          name: "[data-value]",
          value: "string",
          doc: "The selected value in single mode, omitted while nothing is selected."
        },
        %{
          name: "[data-values]",
          value: "JSON array",
          doc: "The selected values in multiple mode."
        },
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "The arrow-key axis and layout direction."
        },
        %{
          name: "[data-loop]",
          value: "\"true\" | \"false\"",
          doc: "Whether arrow-key navigation wraps at the ends."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the whole group is disabled."
        },
        %{
          name: "[data-on-change]",
          value: "string",
          doc: "The server event pushed on a user change."
        },
        %{
          name: "[data-name]",
          value: "string",
          doc: "The form parameter name, with a `[]` suffix in multiple mode."
        },
        %{
          name: "[data-form]",
          value: "string",
          doc: "The form id forwarded to the hidden inputs."
        },
        %{
          name: "role",
          value: "\"radiogroup\" | \"group\"",
          doc: "`radiogroup` in single mode; `group` in multiple mode when `label` is set."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, present when `label` is set."
        }
      ],
      item: [
        %{name: "type", value: "button", doc: "The option is always a button."},
        %{name: "[data-part]", value: "item", doc: "Identifies the option button."},
        %{
          name: "[data-toggle-group-item]",
          value: "boolean",
          doc: "The marker the hook uses to find the options."
        },
        %{name: "[data-value]", value: "string", doc: "The option value."},
        %{
          name: "[data-state]",
          value: "\"on\" | \"off\"",
          doc: "The pressed state, for styling."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the whole group or this option is disabled."
        },
        %{name: "role", value: "radio", doc: "The option role in single mode."},
        %{
          name: "aria-checked",
          value: "\"true\" | \"false\"",
          doc: "The selected state in single mode."
        },
        %{
          name: "aria-pressed",
          value: "\"true\" | \"false\"",
          doc: "The pressed state in multiple mode."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The option's accessible name, present when `aria_label` is set."
        },
        %{
          name: "tabindex",
          value: "\"0\" | \"-1\"",
          doc: "Roving tab stop: `0` for the focusable option, `-1` for the rest."
        },
        %{name: "disabled", value: "boolean", doc: "Disables the option."}
      ],
      input: [
        %{name: "[data-part]", value: "input", doc: "Identifies a hidden form mirror."},
        %{
          name: "[data-toggle-group-input]",
          value: "boolean",
          doc: "Marks the hidden inputs the hook keeps in sync."
        },
        %{name: "type", value: "hidden", doc: "The hidden form mirror."},
        %{name: "name", value: "string", doc: "The group name; multiple mode appends `[]`."},
        %{name: "value", value: "string", doc: "One selected value."}
      ]
    ],
    states: [
      {"on", attr: "[data-state]", value: "on", part: :item, doc: "The option is selected."},
      {"off",
       attr: "[data-state]", value: "off", part: :item, doc: "The option is not selected."},
      {"disabled", attr: "[data-disabled]", doc: "The whole group is disabled."},
      {"item-disabled", attr: "[data-disabled]", part: :item, doc: "One option is disabled."}
    ]
  ]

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
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus into and out of the group. The group is one tab stop."
      },
      %Meta.Keyboard{
        keys: "Arrow keys",
        description: "Move focus to the next or previous enabled option on the orientation axis.
          Single mode also selects the focused option."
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
      root:
        %{
          "id" => Map.get(assigns, :id) || FlintUI.API.use_id("fl-toggle-group"),
          "phx-hook" => hook_name(),
          "data-element" => "toggle_group",
          "data-part" => "root",
          "data-multiple" => multiple,
          "data-value" => if(not multiple, do: List.first(values)),
          "data-values" => if(multiple, do: JSON.encode!(values)),
          "data-orientation" => Map.get(assigns, :orientation, "horizontal"),
          "data-loop" => to_string(Map.get(assigns, :loop, true)),
          "data-disabled" => Map.get(assigns, :disabled, false),
          "data-name" => form_name,
          "data-form" => form,
          "role" => root_role(multiple, Map.get(assigns, :label)),
          "aria-label" => Map.get(assigns, :label)
        }
        |> Map.merge(server_callback_attrs(assigns)),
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

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks on the root and the
      # nested option buttons. These connectors are internal.
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{name: :item_attrs, type: :map, default: %{}, doc: false},
      %{name: :item_style, type: :string, default: nil, doc: false},
      %{
        name: :id,
        type: :any,
        default: nil,
        doc: "Unique component DOM id. Generated when omitted."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "An accessible name for the group, applied as `aria-label`."
      },
      %{
        name: :value,
        type: :any,
        default: nil,
        doc: "The selected value in single mode, or the selected values list in multiple mode."
      },
      %{
        name: :name,
        type: :any,
        default: nil,
        doc: "The form parameter name. Single mode submits one value,
          multiple mode appends `[]` and submits a list."
      },
      %{
        name: :multiple,
        type: :boolean,
        default: false,
        doc: "Whether several options can be selected independently."
      },
      %{
        name: :orientation,
        type: :string,
        default: "horizontal",
        values: ~w(horizontal vertical),
        doc: "The layout direction and the arrow-key axis."
      },
      %{
        name: :loop,
        type: :boolean,
        default: true,
        doc: "Whether arrow-key navigation wraps at the ends."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the whole group is disabled."
      },
      %{
        name: :on_change,
        type: :string,
        default: nil,
        doc: "The server event pushed when the user changes the selection.
          It receives a map with the component's `id` and the new `value`."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the group root."},
      %{
        name: :rest,
        type: :global,
        include: ~w(form),
        doc: "Additional HTML and LiveView attributes, rendered on the group root. A `form`
          attribute is forwarded to the hidden inputs."
      }
    ],
    slots: [
      %{
        name: :toggle,
        required: true,
        doc: "One option. The inner block, when present, replaces the default label content.",
        attrs: [
          %{
            name: :value,
            type: :any,
            required: true,
            doc: "The value submitted while this option is selected."
          },
          %{name: :label, type: :string, doc: "The option label."},
          %{
            name: :icon,
            type: :string,
            doc: "An icon name rendered before the label. The icon is decorative; use `aria_label`
              when the option has no text."
          },
          %{
            name: :aria_label,
            type: :string,
            doc: "An accessible name for the option, useful for icon-only options."
          },
          %{name: :disabled, type: :boolean, doc: "Whether this option alone is disabled."},
          %{name: :class, type: :any, doc: "Additional classes for this option's button."}
        ]
      }
    ]
  )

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
        <FlintUI.Base.icon :if={Map.get(item, :icon)} name={Map.get(item, :icon)} />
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
