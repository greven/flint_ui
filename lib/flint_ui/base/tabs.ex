defmodule FlintUI.Base.Tabs do
  @moduledoc """
  Switches between panels of content with a tab list.

  Tabs are a selection control: exactly one tab is active and the matching
  `tabpanel` is visible. Use the `:tab` and `:panel` slots, matched by `value`.

      <.tabs id="account" value="profile" label="Account sections">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>

        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>

  The active tab is rendered on the server, so the panels are correct without
  JavaScript. The hook then updates the state optimistically on user
  interaction. Set `on_change` to push the new value to the server:

      <.tabs id="account" value={@tab} on_change="account_tab_changed">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>

        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>

  The event payload is `%{"id" => id, "value" => value}`.

  ## Custom triggers

  Set `custom` on a tab to render the trigger yourself. The slot receives the
  trigger attributes through `:let`, which must be spread onto a focusable
  element, usually a button or a link:

      <.tabs id="billing" value="monthly">
        <:tab value="monthly" custom :let={attrs}>
          <.button {attrs} variant="ghost">Monthly</.button>
        </:tab>
        <:tab value="yearly" custom :let={attrs}>
          <.button {attrs} variant="ghost">Yearly</.button>
        </:tab>
      </.tabs>

  Every trigger carries `data-tabs-trigger`, the ARIA wiring, and the state
  attributes; the hook finds triggers through that marker rather than the part
  hook. A composed component keeps its own `data-element` (a `<.button>` stays a
  button) and the trigger keeps `data-part="tab"`, so the behavior does not
  depend on the element type.

  Default triggers are also marked with `data-tabs-tab`; the styled layer scopes
  its trigger visuals to that marker, so a composed button keeps its own variant
  styles. A raw custom `<button>` should set `type="button"` itself; a composed
  button component usually sets it already.

  A custom trigger receives `data-state` (`"active"` or `"inactive"`) and the
  matching `aria-selected`, updated by the hook after a client change, so the
  selected state is not server-only. The styled layer leaves the custom trigger
  alone on purpose, which means the selected treatment is yours to add. Target
  the state in CSS, or use a state variant when your styling tool provides one:

      <.button {attrs} class="aria-selected:bg-inverted aria-selected:text-inverted">
        Monthly
      </.button>

  The same state is available to plain CSS as
  `[data-part="tab"][data-state="active"]`.

  ## Link triggers

  A custom trigger may be a link. This is useful when the active tab belongs in
  the URL and the server should render it:

      <.tabs id="settings" value={@tab} label="Settings sections">
        <:tab value="profile" custom :let={attrs}>
          <.link {attrs} patch={~p"/settings?tab=profile"}>Profile</.link>
        </:tab>
        <:tab value="billing" custom :let={attrs}>
          <.link {attrs} patch={~p"/settings?tab=billing"}>Billing</.link>
        </:tab>
      </.tabs>

  The hook treats a link trigger as navigation-owned: it does not change the
  local state or push `on_change`. The link patch or navigation updates the
  server. Link triggers are also manual: arrow keys move focus and `Enter`
  follows the link.

  ## Guarding a change

  The hook dispatches a cancelable `fl:tabs:before-change` event on the trigger
  before a button tab changes. Calling `preventDefault()` aborts the local
  change, the `fl:tabs:change` event, and the `on_change` push:

      window.addEventListener("fl:tabs:before-change", (event) => {
        if (hasUnsavedChanges() && !confirm("Discard changes?")) {
          event.preventDefault()
        }
      })

  Because `FlintUI.Base.select_tab/3` respects the guard by default, continue after
  an asynchronous confirmation with `force: true`:

      FlintUI.command(js, :tabs, "account", :select, %{value: "billing"}, force: true)

  With a guard, use `activation_mode="manual"` so moving focus with the arrow
  keys does not ask again.

  Link triggers use LiveView's `phx:before-navigate` event instead. It is
  cancelable and fires before `<.link navigate>` and `<.link patch>`
  navigations, but not for server-side pushes, redirects, regular links, form
  submits, or page unloads.

  ## Overflow

  Set `scrollable` when the tab list can be wider than its container. The hook
  keeps the active tab in view and the styled layer makes the list scroll
  horizontally instead of overflowing.

  Set `fadable` to add a fade at the edge that still has hidden tabs. It also
  makes the list scrollable, so the fade has a scroll container. `scrollable`
  alone scrolls without the fade cue.

  ## Find in page

  Set `findable` to mark inactive panels with `hidden="until-found"`. Browsers
  that support it can find text in a hidden panel, reveal it, and the hook then
  selects the matching tab. Browsers without support treat the panel as hidden
  and skip it in find-in-page. The automatic selection bypasses
  `fl:tabs:before-change`.

  ## Accessibility

  The tab list is a `tablist` with an `aria-orientation`. Each trigger is a
  `tab` with `aria-selected` and `aria-controls`; each panel is a
  `tabpanel` labelled by its tab. The active tab has `tabindex="0"` and the
  others `tabindex="-1"`, so the tab list is one tab stop and the arrow keys
  move between tabs.

  A panel receives `tabindex="0"` only when its `focusable` slot attribute is
  set. Set it on panels without focusable content so keyboard users can still
  reach the panel; panels that already contain focusable elements keep the
  default, and Tab moves from the tab list straight into the panel content.

  Give the tab list an accessible name with `label` whenever the page has more
  than one tab list. A disabled tab is skipped by the arrow keys. Do not make a
  disabled tab the active one; if it is, the hook keeps the first enabled tab
  focusable.

  A tab that navigates to a different page is a navigation link, not a tab. Keep
  `role="tab"` only when the trigger controls a `tabpanel` on the same page.

  ## Keyboard

  - `ArrowRight` / `ArrowLeft` - move to the next or previous tab in a
    horizontal list.
  - `ArrowDown` / `ArrowUp` - move to the next or previous tab in a vertical
    list.
  - `Home` / `End` - move to the first or last enabled tab.
  - `Enter` / `Space` - activate the focused button tab. A link trigger follows
    the link with `Enter`; `Space` does not activate a link.
  """

  use FlintUI.Component

  use FlintUI.Behavior,
    hook: "FlintUI.Tabs",
    commands: [
      select: [
        doc:
          "Selects a tab by value. Respects `fl:tabs:before-change` unless `force: true` is passed.",
        payload: "`value` string.",
        result: "`value` selected tab value.",
        helper: :select_tab,
        generate: false
      ]
    ],
    events: [
      before_change: [
        name: "fl:tabs:before-change",
        source: :client,
        doc:
          "Cancelable event dispatched on the trigger before a button tab changes. Call `preventDefault()`
          to abort the local change and the server push. Continue with `FlintUI.command/6` and `force: true`.
          Find-in-page selection bypasses this event."
      ],
      change: [
        source: :client,
        doc:
          "Dispatched on the root after the active tab changes, including find-in-page selection.
          The event detail is a map with `id`, `value`, and `previous`."
      ]
    ],
    server_callbacks: [
      on_change: [payload: [:id, :value]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id."},
        %{name: "phx-hook", value: "FlintUI.Tabs", doc: "The JS hook that powers the component."},
        %{name: "[data-element]", value: "tabs", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{name: "[data-value]", value: "string", doc: "The server-rendered active tab value."},
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "The tab list orientation."
        },
        %{
          name: "[data-activation]",
          value: "\"automatic\" | \"manual\"",
          doc: "How arrow-key focus activates a tab."
        },
        %{
          name: "[data-loop]",
          value: "\"true\" | \"false\"",
          doc: "Whether arrow-key navigation wraps."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the whole tab list is disabled."
        },
        %{
          name: "[data-on-change]",
          value: "string",
          doc: "The server event pushed on a user change."
        },
        %{
          name: "[data-findable]",
          value: "boolean",
          doc: "Present when inactive panels use `hidden=\"until-found\"`."
        },
        %{
          name: "[data-scrollable]",
          value: "boolean",
          doc: "Present when the tab list scrolls horizontally."
        },
        %{name: "[data-fadable]", value: "boolean", doc: "Present when edge fading is enabled."}
      ],
      tablist: [
        %{name: "role", value: "\"tablist\"", doc: "The tab list role."},
        %{
          name: "aria-orientation",
          value: "\"horizontal\" | \"vertical\"",
          doc: "The orientation of the tab list."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, present when `label` is set."
        },
        %{name: "[data-part]", value: "tablist", doc: "Identifies the tab list."},
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "The orientation, for styling."
        },
        %{
          name: "[data-fade-start]",
          value: "boolean",
          doc: "Set by the hook when `fadable` and the tab list can scroll toward the start."
        },
        %{
          name: "[data-fade-end]",
          value: "boolean",
          doc: "Set by the hook when `fadable` and the tab list can scroll toward the end."
        }
      ],
      tab: [
        %{name: "role", value: "\"tab\"", doc: "The tab role."},
        %{
          name: "type",
          value: "button",
          doc:
            "Present on default triggers. Set it on a raw custom button too, so it cannot submit an enclosing form."
        },
        %{name: "id", value: "string", doc: "Derived from the root id and the tab value."},
        %{
          name: "[data-part]",
          value: "tab",
          doc:
            "Identifies the trigger part. A composed component keeps this part hook and its own `data-element`."
        },
        %{
          name: "[data-tabs-trigger]",
          value: "boolean",
          doc:
            "Present on every trigger. The hook uses it to find triggers, so a composed component
            still works after it takes over `data-part`."
        },
        %{
          name: "[data-tabs-tab]",
          value: "boolean",
          doc:
            "Present on default triggers only. The styled layer scopes its trigger visuals to this marker,
            so a custom trigger keeps its own component styles."
        },
        %{name: "[data-value]", value: "string", doc: "The tab value."},
        %{
          name: "[data-state]",
          value: "\"active\" | \"inactive\"",
          doc: "The selection state, for styling."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the tab is disabled."},
        %{
          name: "aria-selected",
          value: "\"true\" | \"false\"",
          doc: "Whether the tab is selected."
        },
        %{
          name: "aria-controls",
          value: "string",
          doc: "The id of the matching panel, when one exists."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "An optional accessible name, present when `aria_label` is set."
        },
        %{
          name: "tabindex",
          value: "\"0\" | \"-1\"",
          doc: "Roving tab stop: `0` for the selected tab, `-1` for the rest."
        },
        %{name: "disabled", value: "boolean", doc: "Disables a default trigger."},
        %{name: "aria-disabled", value: "\"true\"", doc: "Present when the trigger is disabled."}
      ],
      panel: [
        %{name: "role", value: "\"tabpanel\"", doc: "The tab panel role."},
        %{name: "id", value: "string", doc: "Derived from the root id and the panel value."},
        %{name: "[data-part]", value: "panel", doc: "Identifies the panel."},
        %{name: "[data-value]", value: "string", doc: "The value matching the panel's tab."},
        %{
          name: "[data-state]",
          value: "\"active\" | \"inactive\"",
          doc: "The visibility state, for styling."
        },
        %{name: "aria-labelledby", value: "string", doc: "The id of the matching tab."},
        %{name: "tabindex", value: "\"0\"", doc: "Present when the panel is focusable."},
        %{
          name: "hidden",
          value: "true | \"until-found\"",
          doc: "Present while the panel is inactive. `until-found` when `findable` is set."
        }
      ]
    ],
    states: [
      {"active", attr: "[data-state]", value: "active", part: :tab, doc: "The tab is selected."},
      {"inactive",
       attr: "[data-state]", value: "inactive", part: :tab, doc: "The tab is not selected."},
      {"active",
       attr: "[data-state]", value: "active", part: :panel, doc: "The panel is visible."},
      {"inactive",
       attr: "[data-state]", value: "inactive", part: :panel, doc: "The panel is hidden."},
      {"disabled", attr: "[data-disabled]", part: :tab, doc: "The tab is disabled."},
      {"fade-start",
       attr: "[data-fade-start]",
       part: :tablist,
       doc: "The tab list can scroll toward its start edge."},
      {"fade-end",
       attr: "[data-fade-end]",
       part: :tablist,
       doc: "The tab list can scroll toward its end edge."},
      {"disabled", attr: "[data-disabled]", doc: "The tab list is disabled."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :tabs,
      type: :navigation,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "ArrowRight / ArrowLeft",
        description: "Moves to the next or previous tab in a horizontal list."
      },
      %Meta.Keyboard{
        keys: "ArrowDown / ArrowUp",
        description: "Moves to the next or previous tab in a vertical list."
      },
      %Meta.Keyboard{keys: "Home / End", description: "Moves to the first or last enabled tab."},
      %Meta.Keyboard{
        keys: "Enter / Space",
        description:
          "Activates the focused button tab. A link trigger follows the link with `Enter`;
          `Space` does not activate a link."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    tabs = Map.get(assigns, :tab, []) || []
    panels = Map.get(assigns, :panel, []) || []
    active = resolve_active(tabs, Map.get(assigns, :value))
    panel_values = MapSet.new(panels, &to_string(&1.value))

    %{
      root:
        %{
          "id" => assigns.id,
          "phx-hook" => hook_name(),
          "data-element" => "tabs",
          "data-part" => "root",
          "data-value" => active,
          "data-orientation" => assigns.orientation,
          "data-activation" => assigns.activation_mode,
          "data-loop" => to_string(assigns.loop),
          "data-disabled" => assigns.disabled,
          "data-findable" => assigns.findable,
          "data-scrollable" => assigns.scrollable,
          "data-fadable" => assigns.fadable
        }
        |> Map.merge(server_callback_attrs(assigns)),
      tablist: %{
        "role" => "tablist",
        "data-part" => "tablist",
        "data-orientation" => assigns.orientation,
        "aria-orientation" => assigns.orientation,
        "aria-label" => assigns.label
      },
      tab:
        Map.new(tabs, fn tab ->
          {to_string(tab.value), tab_attrs(assigns, tab, active, panel_values)}
        end),
      panel:
        Map.new(panels, fn panel ->
          {to_string(panel.value), panel_attrs(assigns, panel, active)}
        end)
    }
  end

  defp tab_attrs(assigns, tab, active, panel_values) do
    value = to_string(tab.value)
    selected = value == active
    disabled = assigns.disabled or Map.get(tab, :disabled, false)

    %{
      "role" => "tab",
      "id" => "#{assigns.id}-tab-#{value}",
      "data-part" => "tab",
      "data-tabs-trigger" => "",
      "data-value" => value,
      "data-state" => if(selected, do: "active", else: "inactive"),
      "data-disabled" => disabled,
      "aria-selected" => to_string(selected),
      "aria-controls" => aria_controls(assigns, value, panel_values),
      "aria-label" => Map.get(tab, :aria_label),
      "aria-disabled" => disabled && "true",
      "tabindex" => if(selected and not disabled, do: "0", else: "-1"),
      "disabled" => disabled
    }
    |> put_trigger_class(tab)
  end

  defp panel_attrs(assigns, panel, active) do
    value = to_string(panel.value)
    selected = value == active

    %{
      "role" => "tabpanel",
      "id" => "#{assigns.id}-panel-#{value}",
      "data-part" => "panel",
      "data-value" => value,
      "data-state" => if(selected, do: "active", else: "inactive"),
      "aria-labelledby" => "#{assigns.id}-tab-#{value}",
      "tabindex" => if(Map.get(panel, :focusable, false), do: "0"),
      "hidden" => hidden_value(assigns, selected)
    }
    |> put_panel_class(panel)
  end

  # The class is applied to default triggers only. A custom trigger is styled by
  # the element the caller renders.
  defp put_trigger_class(attrs, tab) do
    case {Map.get(tab, :custom, false), Map.get(tab, :class)} do
      {false, class} when not is_nil(class) -> Map.put(attrs, "class", class)
      _ -> attrs
    end
  end

  defp put_panel_class(attrs, panel) do
    case Map.get(panel, :class) do
      nil -> attrs
      class -> Map.put(attrs, "class", class)
    end
  end

  defp aria_controls(assigns, value, panel_values) do
    if MapSet.member?(panel_values, value), do: "#{assigns.id}-panel-#{value}"
  end

  defp hidden_value(_assigns, true), do: nil

  defp hidden_value(assigns, false) do
    if assigns.findable, do: "until-found", else: true
  end

  defp resolve_active([], _value), do: nil

  defp resolve_active(tabs, value) do
    value = value && to_string(value)

    if value not in [nil, ""] and Enum.any?(tabs, &(to_string(&1.value) == value)) do
      value
    else
      first_enabled_value(tabs)
    end
  end

  defp first_enabled_value(tabs) do
    tab = Enum.find(tabs, &(not Map.get(&1, :disabled, false))) || List.first(tabs)
    tab && to_string(tab.value)
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{name: :id, type: :string, required: true, doc: "Unique component DOM id."},
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "An accessible name for the tab list, applied as `aria-label`."
      },
      %{
        name: :value,
        type: :string,
        default: nil,
        doc:
          "The active tab value. Defaults to the first enabled tab when it is missing or does not match a tab."
      },
      %{
        name: :orientation,
        type: :string,
        default: "horizontal",
        values: ~w(horizontal vertical),
        doc: "The orientation of the tab list and the arrow-key axis."
      },
      %{
        name: :activation_mode,
        type: :string,
        default: "automatic",
        values: ~w(automatic manual),
        doc:
          "Whether arrow-key focus selects the tab (`automatic`) or only moves focus (`manual`).
          Use `manual` when guarding changes."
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
        doc: "Whether the whole tab list is disabled."
      },
      %{
        name: :findable,
        type: :boolean,
        default: false,
        doc:
          "Whether inactive panels use `hidden=\"until-found\"`, so browser find-in-page can reveal
          them and select the matching tab."
      },
      %{
        name: :scrollable,
        type: :boolean,
        default: false,
        doc:
          "Whether the tab list scrolls horizontally when its tabs overflow. Horizontal orientation only."
      },
      %{
        name: :fadable,
        type: :boolean,
        default: false,
        doc:
          "Whether to fade the tab list edge that has more tabs. It also makes the list scrollable,
          so use it with a bounded width. Horizontal orientation only."
      },
      %{
        name: :on_change,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when a button tab changes. The event receives a map with the component's `id`
          and the new `value`. Link tabs rely on navigation instead."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :tab,
        required: true,
        doc:
          "One tab. Render the label as the slot content, or set `custom` and render the trigger
          yourself with the provided attributes.",
        attrs: [
          %{
            name: :value,
            type: :string,
            required: true,
            doc: "The tab value. Used in the tab and panel ids, so use a slug."
          },
          %{
            name: :disabled,
            type: :boolean,
            doc: "Whether the tab is disabled. Defaults to `false`."
          },
          %{
            name: :custom,
            type: :boolean,
            doc:
              "Whether the slot renders the trigger. The slot receives the trigger attributes through `:let`. Defaults
              to `false`. A raw custom button should set `type=\"button\"`."
          },
          %{
            name: :aria_label,
            type: :string,
            doc:
              "An accessible name for the trigger, applied as `aria-label`. Useful for icon-only tabs."
          },
          %{
            name: :class,
            type: :any,
            doc:
              "Additional classes for a default trigger. A custom trigger is styled by the element you render."
          }
        ]
      },
      %{
        name: :panel,
        doc: "A panel. Match its value to a tab value.",
        attrs: [
          %{
            name: :value,
            type: :string,
            required: true,
            doc: "The value of the tab this panel belongs to."
          },
          %{
            name: :focusable,
            type: :boolean,
            doc:
              "Whether the panel receives `tabindex=\"0\"`. Defaults to `false`; set it on a panel without focusable
              content so keyboard users can still reach the panel. A panel that already contains focusable elements
              should keep the default, so Tab moves from the tab list straight into the panel content."
          },
          %{name: :class, type: :any, doc: "Additional classes for the panel."}
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:tablist]}>
        <%= for tab <- @tab do %>
          <%= if Map.get(tab, :custom, false) do %>
            {render_slot(tab, @flint_parts[:tab][to_string(tab.value)])}
          <% else %>
            <button
              {@flint_parts[:tab][to_string(tab.value)]}
              data-tabs-tab
              type="button"
            >
              {render_slot(tab)}
            </button>
          <% end %>
        <% end %>
      </div>
      <%= for panel <- @panel do %>
        <div {@flint_parts[:panel][to_string(panel.value)]}>
          {render_slot(panel)}
        </div>
      <% end %>
    </div>
    """
  end

  @doc """
  Selects a tab from a `Phoenix.LiveView.JS` command or a LiveView socket.

  The command respects `fl:tabs:before-change` like a user interaction. Use
  `FlintUI.command(target, :tabs, id, :select, %{value: value}, force: true)` to
  bypass the guard:

      <button phx-click={FlintUI.Base.select_tab("account", "billing")}>Billing</button>
  """
  def select_tab(target \\ %JS{}, id, value) do
    FlintUI.Command.dispatch(target, :tabs, id, :select, %{value: value})
  end
end
