defmodule FlintUI.Base.Button do
  @moduledoc """
  Renders a button that performs an action, or a link styled as a button.

  ## Usage

  ### Basic

  Use the default slot for the label. The styled layer also provides `text` and
  `icon` shortcuts for simple content.

  <!-- flint:example id="button-basic" -->

  ```heex
  <.button>Save</.button>
  <.button icon="lucide-plus">New item</.button>
  ```

  ### Actions and Links

  Use the button form for actions and `href`, `navigate`, or `patch` for links.

  <!-- flint:example id="button-actions-and-links" -->

  ```heex
  <.button phx-click="save">Save</.button>
  <.button navigate={~p"/settings"}>Settings</.button>
  ```

  ### Loading and Disabled

  `loading` marks pending work while preserving focus and the accessible name.
  Announce progress in a separate status region. Use `disabled` for an
  unavailable action, not as a substitute for `loading`.

  <!-- flint:example id="button-pending-save" -->

  ```heex
  <.button loading={@saving} phx-click="save">Save</.button>
  <span role="status">{if @saving, do: "Saving…", else: ""}</span>
  ```

  ### Slots and Triggers

  Use `:leading` and `:trailing` to compose content around the label. Add a
  disclosure chevron with `trigger`, or replace it through `:indicator`.

  <!-- flint:example id="button-slots-and-triggers" -->

  ```heex
  <.button>
    <:leading><.icon name="lucide-plus" /></:leading>
    New item
  </.button>
  <.button trigger>Filters</.button>
  ```

  ## Examples

  ### Icon-only

  Combine `square` with an accessible name.

  <!-- flint:example id="button-icon-only" -->

  ```heex
  <.button icon="lucide-plus" square aria-label="Add item" />
  ```

  ### Button Group

  Use a labelled group when the actions belong together.

  <!-- flint:example id="button-group" -->

  ```heex
  <.group label="Save options" attached>
    <.button variant="solid">Save</.button>
    <.button variant="outline">Cancel</.button>
  </.group>
  ```

  ### Custom Color

  Pass a palette hue or a raw CSS color to `color`.

  <!-- flint:example id="button-custom-color" -->

  ```heex
  <.button variant="solid" color="#1D72FE">Save</.button>
  ```

  ## Accessibility

  Always provide an accessible name. Use `aria-label` or `aria-labelledby` for
  an icon-only button. Action buttons are native `<button>` elements and activate
  with `Enter` and `Space`; links are native `<a>` elements and activate with
  `Enter` only.

  A disabled action button leaves the tab order. A disabled link loses its
  destination, renders `aria-disabled="true"`, and stays focusable so its state
  can be discovered.

  `loading` is not `disabled`: it preserves focus and the accessible name. The
  bundled `flint.js` blocks activation, but always guard the server handler too.
  Without the bundle, pending is advisory. Do not use `disabled={@loading}` or
  `phx-disable-with`; both remove focus or replace the pending content. A pending
  submit button temporarily renders `type="button"` to prevent submission.

  ## Keyboard

  - `Tab` - moves focus to the control. A disabled link stays in the tab order;
    a disabled action button does not.
  - `Enter` - activates an action button or a link. Ignored while pending.
  - `Space` - activates an action button. Does not activate a link; the browser
    scrolls the page. Ignored while pending.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "[data-element]",
          value: "button",
          doc: "Identifies the component type. Shared by the button and link forms."
        },
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc:
            "Present when `disabled` is set. Action buttons also render the native `disabled` attribute; links stay focusable."
        },
        %{
          name: "[data-loading]",
          value: "boolean",
          doc:
            "Present when `loading` is set. The control is pending: focusable unless also hard-disabled,
            and non-activatable while `flint.js` is loaded. Pair it with a status region, `aria-busy` alone does not announce."
        },
        %{
          name: "[data-pending-submit]",
          value: "boolean",
          doc:
            "Present on a pending `type=\"submit\"` button, which renders `type=\"button\"` and therefore does not submit the form.
            Used by `flint.js` to block implicit submission."
        },
        %{
          name: "aria-busy",
          value: "\"true\"",
          doc:
            "Set to `\"true\"` while `loading` is set. Marks the control as updating; use a status region for the announcement."
        },
        %{
          name: "aria-disabled",
          value: "\"true\"",
          doc:
            "Set while the control is pending, and on a disabled link. A pending control stays focusable unless also disabled."
        },
        %{
          name: "role",
          value: "\"link\"",
          doc:
            "Set on a disabled or pending link. A link with no destination has no implicit link role."
        },
        %{
          name: "tabindex",
          value: "\"0\"",
          doc:
            "Set on a disabled or pending link so it stays focusable. Not rendered on action buttons."
        },
        %{
          name: "type",
          value: "\"button\" | \"submit\" | \"reset\"",
          doc:
            "The button type. A pending submit button renders `type=\"button\"` so it does not submit the form.
            Rendered only for an action button."
        },
        %{
          name: "disabled",
          value: "boolean",
          doc: "Disables the action button. Rendered only for an action button."
        }
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "indicator",
          doc: "The decorative disclosure indicator. Rendered when `trigger` is set."
        },
        %{
          name: "[data-default]",
          value: "boolean",
          doc: "Present on the default chevron, absent when the `:indicator` slot is used."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The indicator is decorative; the button's accessible name comes from its content."
        }
      ]
    ],
    states: [
      {"disabled", attr: "[data-disabled]", doc: "The button is disabled."},
      {"loading", attr: "[data-loading]", doc: "The button is loading and cannot be activated."},
      {"pending-submit",
       attr: "[data-pending-submit]",
       doc: "Applied while a submit button is pending; implicit form submission is blocked."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :button,
      type: :action,
      since: "0.1",
      status: :stable
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description:
          "Moves focus to the control. A disabled link stays in the tab order, a disabled action button does not."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Activates an action button or a link. Ignored while pending."
      },
      %Meta.Keyboard{
        keys: "Space",
        description:
          "Activates an action button. Does not activate a link; the browser scrolls the page. Ignored while pending."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    disabled? = disabled?(assigns)
    link? = link?(assigns)
    pending? = assigns.loading
    fallback_link? = link? && (disabled? || pending?)
    pending_submit? = pending? && !link? && assigns.type == "submit"

    root = %{
      "data-element" => "button",
      "data-part" => "root",
      "data-disabled" => disabled?,
      "data-loading" => pending?,
      "aria-busy" => pending? && "true",
      "aria-disabled" => (pending? || (link? && disabled?)) && "true"
    }

    root =
      if fallback_link? do
        Map.merge(root, %{"role" => "link", "tabindex" => "0"})
      else
        root
      end

    root = if pending_submit?, do: Map.put(root, "data-pending-submit", true), else: root

    indicator = %{
      "data-part" => "indicator",
      "aria-hidden" => "true"
    }

    %{root: root, indicator: indicator}
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :type,
        type: :string,
        default: "button",
        values: ~w(button submit reset),
        doc:
          "The button type, defaults to `button`. A pending submit button renders `type=\"button\"` until loading clears.
          Rendered only for an action button."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc:
          "Whether the control is disabled. A button renders the native `disabled` attribute, a link loses its
          destination and stays focusable."
      },
      %{
        name: :loading,
        type: :boolean,
        default: false,
        doc:
          "Whether the control is pending. Sets `aria-busy`, `aria-disabled`, and `data-loading` while keeping
          it focusable unless `disabled` is also set. `flint.js` blocks activation, always guard the server event."
      },
      %{
        name: :trigger,
        type: :boolean,
        default: false,
        doc:
          "Whether to render the default disclosure indicator. The controlling overlay owns the trigger state and ARIA.
          This only adds the decorative chevron, which rotates when the button has `aria-expanded=\"true\"`."
      },
      %{
        name: :rest,
        type: :global,
        include:
          ~w(href navigate patch replace method csrf_token target rel download hreflang referrerpolicy name value form
            formaction formenctype formmethod formnovalidate formtarget popovertarget autofocus command commandfor),
        doc:
          "Additional HTML attributes. Pass `href`, `navigate`, or `patch` to render a link instead of a button.
          Use the link form for navigation and the button form for actions."
      }
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The content of the button."},
      %{
        name: :indicator,
        doc:
          "A custom disclosure indicator rendered instead of the default chevron when `trigger` is set."
      }
    ]
  )

  @impl true
  def render(assigns) do
    cond do
      link?(assigns) && (disabled?(assigns) || assigns.loading) ->
        assigns = assign(assigns, :rest, drop_navigation(assigns.rest))

        ~H"""
        <a {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
          {indicator(assigns)}
        </a>
        """

      link?(assigns) ->
        ~H"""
        <.link {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
          {indicator(assigns)}
        </.link>
        """

      true ->
        assigns = assign(assigns, :rest, drop_navigation(assigns.rest))

        ~H"""
        <button {@rest} type={button_type(assigns)} disabled={@disabled} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
          {indicator(assigns)}
        </button>
        """
    end
  end

  defp indicator(assigns) do
    if assigns.trigger do
      ~H"""
      <span {@flint_parts[:indicator]} data-default={@indicator == []}>
        <%= if @indicator == [] do %>
          <svg viewBox="0 0 24 24" fill="none" width="16" height="16" focusable="false">
            <path
              d="m6 9 6 6 6-6"
              stroke="currentColor"
              stroke-linecap="round"
              stroke-linejoin="round"
              stroke-width="2"
            />
          </svg>
        <% else %>
          {render_slot(@indicator)}
        <% end %>
      </span>
      """
    end
  end

  defp button_type(%{loading: true, type: "submit"}), do: "button"
  defp button_type(assigns), do: assigns.type

  defp link?(assigns) do
    rest = Map.get(assigns, :rest, %{})
    Enum.any?([:href, :navigate, :patch], &present?(rest[&1]))
  end

  defp present?(value), do: value not in [nil, false, ""]

  defp disabled?(assigns), do: assigns.disabled

  defp drop_navigation(rest) do
    Map.drop(rest, [
      :href,
      :navigate,
      :patch,
      :replace,
      :method,
      :csrf_token,
      :target,
      :rel,
      :download,
      :hreflang,
      :referrerpolicy
    ])
  end
end
