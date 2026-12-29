defmodule FlintUI.Base.CloseButton do
  @moduledoc """
  Renders a native button that closes or dismisses the surrounding surface.

  The component owns the close-specific contract: a native `<button>` with
  `type="button"` and an `aria-label` that names the action. The behavior stays
  with the surface that owns it, so pass `phx-click` or any other event hook
  through the global attributes:

      <.close_button label="Close settings" phx-click={FlintUI.Base.close_modal("settings")} />

  The default content is a decorative inline SVG cross, centered by geometry
  rather than font metrics so it sits true in any context. Pass an icon as the
  default slot to replace it; the styled wrapper supplies a close icon unless
  the slot is set. Keep the label specific when several close controls share a
  page ("Close dialog" vs "Close notification").

  Position the button in the surface that owns the dismiss action. The base is
  unstyled, and the styled wrapper keeps the visual treatment quiet so it fits
  inside dialogs, drawers, alerts, badges, and custom panels.

  ## Accessibility

  The button is a normal `<button>`, so `Enter` and `Space` activate it and the
  browser exposes the button role. `label` becomes `aria-label`, which keeps the
  accessible name explicit when the visible content is only an icon. The icon is
  decorative; never rely on it as the name.

  Do not wrap the button in a link or another button. If the surface is a
  dialog, give the dialog a name and position this control inside it so it
  stays in the dialog's focus order.

  ## Keyboard

  - `Tab` / `Shift+Tab` - moves focus to the button in DOM order.
  - `Enter` / `Space` - activates the button.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "close_button", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "Identifies the root element. A composing component may set its own part name."
        },
        %{
          name: "type",
          value: "button",
          doc: "Prevents the close button from submitting an enclosing form."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name from `label`; the icon is decorative."
        }
      ],
      close_icon: [
        %{
          name: "[data-part]",
          value: "close-icon",
          doc:
            "Identifies the fallback close glyph. It renders only when the default slot is empty,
            the styled wrapper supplies an icon instead."
        },
        %{name: "aria-hidden", value: "true", doc: "The fallback glyph is decorative."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :close_button,
      type: :action,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "type" => "button",
        "data-element" => "close_button",
        "data-part" => "root",
        "aria-label" => assigns.label
      },
      close_icon: %{"data-part" => "close-icon", "aria-hidden" => "true"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :label,
        type: :string,
        default: "Close",
        doc:
          "The accessible name, rendered as `aria-label`. Say what closes when the surface is not obvious,
          for example \"Close settings\"."
      },
      %{
        name: :rest,
        type: :global,
        doc:
          "Additional HTML attributes. Set `phx-click` or another event hook here; the component owns only the close contract."
      }
    ],
    slots: [
      %{
        name: :inner_block,
        doc:
          "The visible content, normally an icon. The base falls back to a decorative SVG cross,
          the styled wrapper supplies a close icon when the slot is empty."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <% content = render_slot(@inner_block) %>
    <button {@rest} {@flint_parts[:root]}>
      <%= if present?(content) do %>
        {content}
      <% else %>
        <svg
          {@flint_parts[:close_icon]}
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="1.5"
          stroke-linecap="round"
          width="1em"
          height="1em"
        >
          <path d="M18 6 6 18" />
          <path d="m6 6 12 12" />
        </svg>
      <% end %>
    </button>
    """
  end

  defp present?(nil), do: false
  defp present?(value) when is_binary(value), do: String.trim(value) != ""

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
