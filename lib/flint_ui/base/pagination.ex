defmodule FlintUI.Base.Pagination do
  @moduledoc """
  Shows page controls for a paged collection.

  Pagination is content-agnostic: it receives a current page and a page count,
  never the collection itself. Use it below a table, a card grid, search
  results, or a page-level archive.

  Link mode builds a destination for every page from `page_path`:

      <.pagination
        page={@page}
        page_count={@page_count}
        page_path={&~p"/posts?page=\#{&1}"}
      />

      <.pagination
        page={@page}
        page_count={@page_count}
        page_path={&~p"/posts?page=\#{&1}"}
        navigation="patch"
      />

  Event mode renders buttons and pushes `on_change` instead:

      <.pagination
        page={@page}
        page_count={@page_count}
        on_change="page_changed"
      />

  The event payload is `%{"id" => id, "page" => page}`. Pass exactly one of
  `page_path` and `on_change`; the component raises when both or neither is set.

  ## Page window

  The first and last pages are always shown. The window is `sibling_count`
  pages on each side of the current page and shifts toward the nearest edge so
  it keeps its width. An ellipsis stands in for a skipped range of two or more
  pages. When the whole range fits, every page renders.

  A `page_count` of `0` renders nothing. `page` is clamped to the valid range,
  so a stale page number cannot produce links to pages that do not exist.

  ## Link and event modes

  `navigation` selects how a destination is applied: `navigate` for a LiveView
  navigation, `patch` for a patch, and `href` for a plain anchor. Every numbered
  page keeps a destination, including the current page, which also carries
  `aria-current="page"`.

  Event mode uses native buttons. The current page has no click handler, so
  activating it does not push a redundant event. Boundary controls have neither
  a destination nor a handler.

  ## Accessibility

  The root is a labelled `nav` landmark, the list is a native `ul`, and each
  control sits in an `li`. `label` names the landmark; set it to the collection
  when the page carries more than one pagination ("Search results", "Invoices").

  The current page carries `aria-current="page"`. Page controls are named
  "Go to page N", and the current page is "Page N". Prev and next are named
  "Go to previous page" and "Go to next page".

  A disabled boundary control stays focusable so its state is discoverable. In
  link mode it renders an anchor without a destination, with `role="link"`,
  `tabindex="0"`, and `aria-disabled="true"`. Event mode keeps a native button
  and omits the native `disabled` attribute for the same reason.

  Ellipses are decorative and hidden from assistive technology.

  ## Keyboard

  - `Tab` - moves through the enabled controls. Disabled boundary controls stay
    in the tab order.
  - `Enter` - follows a link in link mode, or activates a button in event mode.
  - `Space` - activates a button in event mode. It does not activate a link.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "Unique component DOM id. Derived when `on_change` is set and no `id` is given."
        },
        %{name: "[data-element]", value: "pagination", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the navigation landmark."},
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name of the navigation landmark."
        }
      ],
      list: [
        %{
          name: "[data-part]",
          value: "list",
          doc: "Identifies the list that holds the page controls."
        }
      ],
      item: [
        %{
          name: "[data-part]",
          value: "item",
          doc: "Identifies one list item around a control or an ellipsis."
        }
      ],
      prev: [
        %{name: "[data-part]", value: "prev", doc: "Identifies the previous-page control."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present on the first page, when there is no previous page."
        },
        %{
          name: "aria-disabled",
          value: "true",
          doc: "Marks the disabled previous control on the first page."
        },
        %{
          name: "aria-label",
          value: "\"Go to previous page\"",
          doc: "The accessible name of the previous control."
        },
        %{
          name: "role",
          value: "\"link\"",
          doc: "Set on a disabled link, which has no destination and no implicit link role."
        },
        %{name: "tabindex", value: "\"0\"", doc: "Set on a disabled link so it stays focusable."},
        %{
          name: "phx-click",
          value: "string",
          doc: "The `on_change` event pushed when the control is activated in event mode."
        },
        %{
          name: "phx-value-id",
          value: "string",
          doc: "The root id sent with the event payload in event mode."
        },
        %{
          name: "phx-value-page",
          value: "string",
          doc: "The target page sent with the event payload in event mode."
        }
      ],
      page: [
        %{name: "[data-part]", value: "page", doc: "Identifies a numbered page control."},
        %{
          name: "[data-state]",
          value: "\"on\"",
          doc: "Present on the current page control, for styling."
        },
        %{name: "aria-current", value: "page", doc: "Present on the current page control."},
        %{
          name: "aria-label",
          value: "string",
          doc: "The page number, named for assistive technology."
        },
        %{
          name: "phx-click",
          value: "string",
          doc: "The `on_change` event pushed when the control is activated in event mode."
        },
        %{
          name: "phx-value-id",
          value: "string",
          doc: "The root id sent with the event payload in event mode."
        },
        %{
          name: "phx-value-page",
          value: "string",
          doc: "The page number sent with the event payload in event mode."
        }
      ],
      ellipsis: [
        %{
          name: "[data-part]",
          value: "ellipsis",
          doc: "Identifies the decorative marker for a skipped page range."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "Hides the decorative ellipsis from assistive technology."
        }
      ],
      next: [
        %{name: "[data-part]", value: "next", doc: "Identifies the next-page control."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present on the last page, when there is no next page."
        },
        %{
          name: "aria-disabled",
          value: "true",
          doc: "Marks the disabled next control on the last page."
        },
        %{
          name: "aria-label",
          value: "\"Go to next page\"",
          doc: "The accessible name of the next control."
        },
        %{
          name: "role",
          value: "\"link\"",
          doc: "Set on a disabled link, which has no destination and no implicit link role."
        },
        %{name: "tabindex", value: "\"0\"", doc: "Set on a disabled link so it stays focusable."},
        %{
          name: "phx-click",
          value: "string",
          doc: "The `on_change` event pushed when the control is activated in event mode."
        },
        %{
          name: "phx-value-id",
          value: "string",
          doc: "The root id sent with the event payload in event mode."
        },
        %{
          name: "phx-value-page",
          value: "string",
          doc: "The target page sent with the event payload in event mode."
        }
      ]
    ],
    states: [
      {"current",
       attr: "[aria-current]",
       value: "page",
       part: :page,
       doc: "The control for the page currently being viewed."},
      {"disabled",
       selector:
         "[data-element=\"pagination\"] [data-part]:is([data-part=\"prev\"], [data-part=\"next\"])[data-disabled]",
       doc: "A boundary control with no previous or next page."}
    ]
  ]

  @navigations ~w(navigate patch href)

  @impl true
  def meta do
    %Meta{
      name: :pagination,
      type: :navigation,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description:
          "Moves through the enabled controls. Disabled boundary controls stay in the tab order."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Follows a link in link mode, or activates a button in event mode."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Activates a button in event mode. Does not activate a link."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "on_change",
        source: :server,
        doc:
          "The event configured by the `on_change` attribute, pushed with `%{\"id\" => id, \"page\" => page}`
          when a page control is activated. Requires a connected LiveView."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    config = config!(assigns)

    root =
      %{
        "data-element" => "pagination",
        "data-part" => "root",
        "aria-label" => config.label
      }
      |> put_id(derived_id(assigns, config))

    %{
      root: root,
      list: %{"data-part" => "list"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :page,
        type: :integer,
        required: true,
        doc: "The current page, starting at `1`. Clamped to the valid range."
      },
      %{
        name: :page_count,
        type: :integer,
        required: true,
        doc: "The total number of pages. `0` renders nothing."
      },
      %{
        name: :sibling_count,
        type: :integer,
        default: 1,
        doc: "The number of pages shown on each side of the current page."
      },
      %{
        name: :label,
        type: :string,
        default: "Pagination",
        doc:
          "The accessible name of the navigation landmark. Name the collection when the page carries more than one pagination."
      },
      %{
        name: :page_path,
        type: :fun,
        default: nil,
        doc:
          "A function that receives a page number and returns its destination. Required unless `on_change` is set."
      },
      %{
        name: :navigation,
        type: :string,
        default: "navigate",
        values: @navigations,
        doc:
          "How `page_path` is applied: `navigate` for a LiveView navigation, `patch` for a patch,
          or `href` for a plain anchor. Ignored in event mode."
      },
      %{
        name: :on_change,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when a page control is activated. Mutually exclusive with `page_path`.
          The payload is `%{\"id\" => id, \"page\" => page}`."
      },
      %{
        name: :id,
        type: :any,
        default: nil,
        doc: "The root id. Derived when `on_change` is set and no id is given, so multiple
          paginations stay distinguishable."
      },
      %{
        name: :prev_icon,
        type: :string,
        default: nil,
        doc: "An icon class for the previous control. Falls back to visible `Previous` text."
      },
      %{
        name: :next_icon,
        type: :string,
        default: nil,
        doc: "An icon class for the next control. Falls back to visible `Next` text."
      },
      %{
        name: :ellipsis_icon,
        type: :string,
        default: nil,
        doc: "An icon class for the skipped-range marker. Falls back to `…`."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the navigation root."
      },
      # The styled wrapper supplies the control treatment through this connector.
      %{name: :control_attrs, type: :map, default: %{}, doc: false},
      %{name: :rest, type: :global, doc: "Additional HTML attributes on the root `nav`."}
    ]
  )

  @impl true
  def render(assigns) do
    config = config!(assigns)
    {page, page_count} = clamp_page(assigns.page, assigns.page_count)

    if page_count == 0 do
      ~H""
    else
      items = page_items(page, page_count, config.sibling_count)
      root_id = Map.get(assigns.flint_parts[:root], "id")

      assigns =
        assigns
        |> assign(:config, config)
        |> assign(:page, page)
        |> assign(:page_count, page_count)
        |> assign(:items, items)
        |> assign(:prev_disabled, page <= 1)
        |> assign(:next_disabled, page >= page_count)
        |> assign(:root_id, root_id)

      ~H"""
      <nav {@rest} {@flint_parts[:root]} class={@class}>
        <ul {@flint_parts[:list]}>
          <li data-part="item">
            <.control
              kind={:prev}
              page={@page - 1}
              disabled={@prev_disabled}
              config={@config}
              root_id={@root_id}
              control_attrs={@control_attrs}
              prev_icon={@prev_icon}
              next_icon={@next_icon}
            />
          </li>

          <%= for item <- @items do %>
            <li data-part="item">
              <.ellipsis :if={item.type == :ellipsis} icon={@ellipsis_icon} />
              <.control
                :if={item.type == :page}
                kind={:page}
                page={item.page}
                current={item.page == @page}
                config={@config}
                root_id={@root_id}
                control_attrs={@control_attrs}
                prev_icon={@prev_icon}
                next_icon={@next_icon}
              />
            </li>
          <% end %>

          <li data-part="item">
            <.control
              kind={:next}
              page={@page + 1}
              disabled={@next_disabled}
              config={@config}
              root_id={@root_id}
              control_attrs={@control_attrs}
              prev_icon={@prev_icon}
              next_icon={@next_icon}
            />
          </li>
        </ul>
      </nav>
      """
    end
  end

  schema_attrs(:control,
    attrs: [
      %{name: :kind, type: :atom, required: true},
      %{name: :page, type: :integer, default: nil},
      %{name: :current, type: :boolean, default: false},
      %{name: :disabled, type: :boolean, default: false},
      %{name: :config, type: :map, required: true},
      %{name: :root_id, type: :string, default: nil},
      %{name: :control_attrs, type: :map, default: %{}},
      %{name: :prev_icon, type: :string, default: nil},
      %{name: :next_icon, type: :string, default: nil}
    ]
  )

  defp control(assigns) do
    mode = control_mode(assigns)

    assigns =
      assigns
      |> assign(:mode, mode)
      |> assign(:semantic, semantic_attrs(assigns))
      |> assign(:event_attrs, event_attrs(assigns, mode))
      |> assign(:destination, destination(assigns, mode))

    ~H"""
    <.link
      :if={@mode == :navigate}
      navigate={@destination}
      {@semantic}
      {@control_attrs}
    >
      <.control_content {assigns} />
    </.link>

    <.link :if={@mode == :patch} patch={@destination} {@semantic} {@control_attrs}>
      <.control_content {assigns} />
    </.link>

    <a :if={@mode == :href} href={@destination} {@semantic} {@control_attrs}>
      <.control_content {assigns} />
    </a>

    <a
      :if={@mode == :link_disabled}
      role="link"
      tabindex="0"
      {@semantic}
      {@control_attrs}
    >
      <.control_content {assigns} />
    </a>

    <button :if={@mode == :event} type="button" {@event_attrs} {@semantic} {@control_attrs}>
      <.control_content {assigns} />
    </button>

    <button
      :if={@mode in [:event_current, :event_disabled]}
      type="button"
      {@semantic}
      {@control_attrs}
    >
      <.control_content {assigns} />
    </button>
    """
  end

  schema_attrs(:control_content,
    attrs: [
      %{name: :kind, type: :atom, required: true},
      %{name: :page, type: :integer, default: nil},
      %{name: :prev_icon, type: :string, default: nil},
      %{name: :next_icon, type: :string, default: nil}
    ]
  )

  defp control_content(assigns) do
    ~H"""
    <FlintUI.Base.icon :if={@kind == :prev and @prev_icon} name={@prev_icon} />
    <span :if={@kind == :prev and !@prev_icon}>Previous</span>
    <FlintUI.Base.icon :if={@kind == :next and @next_icon} name={@next_icon} />
    <span :if={@kind == :next and !@next_icon}>Next</span>
    <span :if={@kind == :page}>{@page}</span>
    """
  end

  schema_attrs(:ellipsis,
    attrs: [
      %{name: :icon, type: :string, default: nil}
    ]
  )

  defp ellipsis(assigns) do
    ~H"""
    <span data-part="ellipsis" aria-hidden="true">
      <FlintUI.Base.icon :if={@icon} name={@icon} />
      <span :if={!@icon}>…</span>
    </span>
    """
  end

  defp control_mode(assigns) do
    cond do
      assigns.config.on_change && assigns.disabled -> :event_disabled
      assigns.config.on_change && assigns.current -> :event_current
      assigns.config.on_change -> :event
      assigns.disabled -> :link_disabled
      true -> assigns.config.navigation
    end
  end

  defp semantic_attrs(assigns) do
    %{"data-part" => Atom.to_string(assigns.kind), "aria-label" => control_label(assigns)}
    |> maybe_put("aria-current", assigns.current && "page")
    |> maybe_put("data-state", assigns.current && "on")
    |> maybe_put("data-disabled", assigns.disabled)
    |> maybe_put("aria-disabled", assigns.disabled && "true")
  end

  defp control_label(%{kind: :prev}), do: "Go to previous page"
  defp control_label(%{kind: :next}), do: "Go to next page"

  defp control_label(%{kind: :page, current: true, page: page}),
    do: "Page #{page}"

  defp control_label(%{kind: :page, page: page}), do: "Go to page #{page}"

  defp event_attrs(assigns, :event) do
    %{
      "phx-click" => assigns.config.on_change,
      "phx-value-id" => assigns.root_id,
      "phx-value-page" => to_string(assigns.page)
    }
  end

  defp event_attrs(_assigns, _mode), do: %{}

  defp destination(_assigns, mode)
       when mode not in [:navigate, :patch, :href],
       do: nil

  defp destination(assigns, _mode) do
    assigns.config.page_path.(assigns.page)
  end

  defp config!(assigns) do
    page_path = Map.get(assigns, :page_path)
    on_change = Map.get(assigns, :on_change)
    navigation = Map.get(assigns, :navigation, "navigate")
    sibling_count = Map.get(assigns, :sibling_count, 1)

    unless navigation in @navigations do
      raise ArgumentError,
            "expected :navigation to be one of #{inspect(@navigations)}, got: #{inspect(navigation)}"
    end

    unless is_integer(sibling_count) and sibling_count >= 0 do
      raise ArgumentError,
            "expected :sibling_count to be a non-negative integer, got: #{inspect(sibling_count)}"
    end

    case {present?(page_path), present?(on_change)} do
      {true, true} ->
        raise ArgumentError, "pass either :page_path or :on_change, not both"

      {false, false} ->
        raise ArgumentError, "pass :page_path for link mode or :on_change for event mode"

      _ ->
        :ok
    end

    if present?(page_path) and not is_function(page_path, 1) do
      raise ArgumentError, "expected :page_path to be a function of arity 1"
    end

    %{
      label: Map.get(assigns, :label, "Pagination") || "Pagination",
      sibling_count: sibling_count,
      navigation: String.to_atom(navigation),
      page_path: page_path,
      on_change: on_change
    }
  end

  defp clamp_page(page, page_count) do
    unless is_integer(page) do
      raise ArgumentError, "expected :page to be an integer, got: #{inspect(page)}"
    end

    unless is_integer(page_count) and page_count >= 0 do
      raise ArgumentError,
            "expected :page_count to be a non-negative integer, got: #{inspect(page_count)}"
    end

    page =
      cond do
        page_count == 0 -> 1
        page < 1 -> 1
        page > page_count -> page_count
        true -> page
      end

    {page, page_count}
  end

  defp page_items(page, page_count, siblings) do
    if page_count <= 2 * siblings + 5 do
      Enum.map(1..page_count, &%{type: :page, page: &1})
    else
      {start, stop} =
        cond do
          page - siblings <= 2 ->
            {2, min(2 * siblings + 2, page_count - 1)}

          page + siblings >= page_count - 1 ->
            {max(page_count - 2 * siblings - 1, 2), page_count - 1}

          true ->
            {page - siblings, page + siblings}
        end

      # An ellipsis only replaces a gap of two or more pages.
      start = if start == 3, do: 2, else: start
      stop = if stop == page_count - 2, do: page_count - 1, else: stop

      left = if start > 2, do: [%{type: :ellipsis}], else: []
      right = if stop < page_count - 1, do: [%{type: :ellipsis}], else: []

      [%{type: :page, page: 1}] ++
        left ++
        Enum.map(start..stop, &%{type: :page, page: &1}) ++
        right ++
        [%{type: :page, page: page_count}]
    end
  end

  defp derived_id(assigns, config) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      id when not is_nil(id) ->
        to_string(id)

      _ ->
        if config.on_change, do: FlintUI.API.use_id("fl-pagination")
    end
  end

  defp put_id(attrs, nil), do: attrs
  defp put_id(attrs, id), do: Map.put(attrs, "id", id)

  defp maybe_put(attrs, _key, value) when value in [nil, false], do: attrs
  defp maybe_put(attrs, key, value), do: Map.put(attrs, key, value)

  defp present?(value), do: value not in [nil, false, ""]
end
