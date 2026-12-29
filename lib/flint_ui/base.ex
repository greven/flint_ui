defmodule FlintUI.Base do
  @moduledoc """
  The headless (unstyled) base components.

  Each component is implemented as a `FlintUI.Base.<Name>` module implementing
  the `FlintUI.Component` behaviour; this module compiles the public component
  functions ([button](`FlintUI.Base.Button`) and friends) from those implementations,
  the same code path consumers use.

  ## Usage

      defmodule MyAppWeb.Plain do
        use Phoenix.Component
        use FlintUI.Base
      end

  Then render components with full control over markup:

      <.button phx-click="save">Save</.button>

  or call them fully qualified when mixing with the styled components:

      <FlintUI.Base.button phx-click="save">Save</FlintUI.Base.button>

  `use FlintUI.Base` also imports `FlintUI.Helpers` and the
  CoreComponents-compatible helpers (`flash/1`, `flash_group/1`, `command/4..6`)
  from `FlintUI`. Pass `only: [:button, :input]` or `except: [:calendar]` to
  import a subset, or `prefix: "fl"` to define prefixed copies in the caller.

  Like `use FlintUI`, it expects the module to already have the Phoenix
  component setup (`use Phoenix.Component`, `use Phoenix.LiveView`, or
  `use Phoenix.LiveComponent` — the standard HTML helpers have it); add
  `use Phoenix.Component` first in a standalone module.

  For the styled components, see `use FlintUI`.
  """

  use Phoenix.Component

  @components [
    {:accordion, [:open_accordion_item, :close_accordion_item, :toggle_accordion_item]},
    {:accordion_item, []},
    {:alert, [:close_alert]},
    {:avatar, []},
    {:avatar_group, []},
    {:badge, []},
    {:breadcrumbs, []},
    {:breadcrumbs_item, []},
    {:button, []},
    {:calendar, []},
    {:card, []},
    {:checkbox, []},
    {:checkbox_group, []},
    {:close_button, []},
    {:cluster, []},
    {:collapsible, []},
    {:color_swatch, []},
    {:container, []},
    {:copy_button, []},
    {:data_list, []},
    {:data_list_item, []},
    {:date, []},
    {:date_picker, []},
    {:drawer, []},
    {:dropdown, []},
    {:dropdown_group, []},
    {:dropdown_header, []},
    {:dropdown_item, []},
    {:dropdown_separator, []},
    {:dropdown_sub, []},
    {:empty, []},
    {:field_group, []},
    {:file_upload, []},
    {:flag, []},
    {:group, []},
    {:header, []},
    {:heading, []},
    {:icon, []},
    {:image, []},
    {:indicator, []},
    {:input, []},
    {:intersect, []},
    {:item, []},
    {:item_group, []},
    {:kbd, []},
    {:known_date, []},
    {:label, []},
    {:list, []},
    {:loading, []},
    {:loading_text, []},
    {:menu_mark, []},
    {:modal, []},
    {:navbar, []},
    {:navbar_item, []},
    {:navbar_menu, []},
    {:navbar_menu_item, []},
    {:navlist, []},
    {:navlist_group, []},
    {:navlist_item, []},
    {:number, []},
    {:number_input, []},
    {:page_content, []},
    {:page_header, []},
    {:page_section, []},
    {:pagination, []},
    {:pin_input, []},
    {:popover, []},
    {:progress, []},
    {:progress_group, []},
    {:progress_ring, []},
    {:prose, []},
    {:radio, []},
    {:radio_group, []},
    {:relative_time, []},
    {:scroll_area, []},
    {:select, []},
    {:separator, []},
    {:shell, []},
    {:skeleton, []},
    {:slider, []},
    {:stack, []},
    {:switch, []},
    {:switch_group, []},
    {:table, []},
    {:tabs, []},
    {:text, []},
    {:textarea, []},
    {:timeline, []},
    {:timeline_item, []},
    {:toast, []},
    {:toaster, []},
    {:toggle, []},
    {:toggle_group, []},
    {:tooltip, []}
  ]

  defmacro __using__(opts) do
    only = Keyword.get(opts, :only, :all)
    except = Keyword.get(opts, :except, [])
    prefix = Keyword.get(opts, :prefix)

    components =
      Enum.filter(@components, fn {name, _aux} ->
        if is_list(only), do: name in only, else: name not in except
      end)

    if prefix do
      calls =
        for {name, aux} <- components do
          aux = aux ++ FlintUI.Behavior.command_helpers_for(name)

          quote do
            FlintUI.API.component(unquote(name), other: unquote(aux), prefix: unquote(prefix))
          end
        end

      quote do
        require FlintUI.API

        import FlintUI,
          only: [
            sound_provider: 1,
            flash: 1,
            flash_group: 1,
            command: 4,
            command: 5,
            command: 6
          ]

        import FlintUI.Helpers
        unquote_splicing(calls)
      end
    else
      # Reuse the functions compiled into FlintUI.Base.
      names =
        MapSet.new(
          Enum.flat_map(components, fn {name, aux} ->
            [name | aux ++ FlintUI.Behavior.command_helpers_for(name)]
          end)
        )

      imports =
        for {name, arity} <- __MODULE__.__info__(:functions),
            MapSet.member?(names, name),
            do: {name, arity}

      quote do
        import FlintUI.Base, only: unquote(imports)

        import FlintUI,
          only: [
            sound_provider: 1,
            flash: 1,
            flash_group: 1,
            command: 4,
            command: 5,
            command: 6
          ]

        import FlintUI.Helpers
      end
    end
  end

  @doc """
  Returns the names of the components registered by the library.
  """
  def components, do: Enum.map(@components, fn {name, _aux} -> name end)

  # Define this library's own components through the same code path consumers use.
  for {name, aux} <- @components do
    aux = aux ++ FlintUI.Behavior.command_helpers_for(name)

    Code.eval_quoted(
      quote do
        require FlintUI.API
        FlintUI.API.component(unquote(name), other: unquote(aux))
      end,
      [],
      __ENV__
    )
  end
end
