defmodule FlintUIDocsWeb.Nav do
  @moduledoc """
  The single source of truth for the docs navigation.
  """

  alias FlintUIDocsWeb.Templates

  @type page :: %{
          required(:id) => atom(),
          required(:label) => String.t(),
          required(:path) => String.t(),
          optional(:name) => atom(),
          optional(:children) => [page()]
        }

  @type group :: %{
          required(:label) => String.t(),
          required(:icon) => String.t(),
          required(:pages) => [page()]
        }

  @type section :: %{
          required(:id) => atom(),
          required(:label) => String.t(),
          required(:icon) => String.t(),
          optional(:badge) => String.t(),
          required(:groups) => [group()]
        }

  @doc """
  Returns the top-level sections in display order.
  """
  def sections do
    [
      %{
        id: :getting_started,
        label: "Get Started",
        icon: "lucide-square-play",
        groups: getting_started_groups()
      },
      %{id: :guides, label: "Guides", icon: "lucide-map", groups: guide_groups()},
      %{
        id: :components,
        label: "Components",
        icon: "lucide-atom",
        groups: component_groups()
      },
      %{
        id: :templates,
        label: "Templates",
        icon: "lucide-layers",
        badge: "Pro",
        groups: template_groups()
      }
    ]
  end

  defp template_groups do
    [
      %{
        label: "Application",
        icon: "lucide-layout-grid",
        pages:
          Templates.nav_pages() ++ [%{id: :blocks, label: "Blocks", path: "/templates/blocks"}]
      }
    ]
  end

  defp getting_started_groups do
    [
      %{
        label: "Overview",
        icon: "lucide-book-open",
        pages: [
          %{id: :introduction, label: "Introduction", path: "/getting-started/introduction"},
          %{id: :installation, label: "Installation", path: "/getting-started/installation"},
          %{id: :styling, label: "Styling", path: "/getting-started/styling"}
        ]
      }
    ]
  end

  defp guide_groups do
    [
      %{
        label: "Theming",
        icon: "lucide-palette",
        pages: [
          %{id: :theming, label: "Overview", path: "/guides/theming"},
          %{id: :theming_color, label: "Color", path: "/guides/theming/color"},
          %{id: :theming_themes, label: "Themes", path: "/guides/theming/themes"},
          %{
            id: :theming_tokens,
            label: "Design Tokens",
            path: "/guides/theming/tokens",
            children: FlintUIDocsWeb.Theme.Tokens.nav_pages()
          },
          %{
            id: :theming_customizing,
            label: "Customizing",
            path: "/guides/theming/customizing"
          },
          %{
            id: :theming_css_utilities,
            label: "CSS Utilities",
            path: "/guides/theming/css-utilities"
          }
        ]
      },
      %{
        label: "Interaction",
        icon: "lucide-volume-2",
        pages: [%{id: :sound, label: "Sounds", path: "/guides/sound"}]
      },
      %{
        label: "Data",
        icon: "lucide-database",
        pages: [%{id: :formatting, label: "Formatting", path: "/guides/formatting"}]
      },
      %{
        label: "Assets",
        icon: "lucide-shapes",
        pages: [
          %{id: :icons, label: "Icons", path: "/guides/icons"},
          %{id: :flags, label: "Flags", path: "/guides/flags"}
        ]
      }
    ]
  end

  defp component_groups do
    FlintUI.Docs.grouped_components()
    |> Enum.map(fn {type, names} ->
      %{
        label: type_label(type),
        icon: type_icon(type),
        pages: component_pages(names)
      }
    end)
  end

  # A related component opts into the sidebar grouping from the other side,
  # with `{name, nav: true}` in its styled entry. Nesting stays inside one type
  # group so every section keeps a single component category.
  defp component_pages(names) do
    names = Enum.sort(names)
    name_set = MapSet.new(names)

    children_by_parent =
      Map.new(names, fn name ->
        children =
          name
          |> FlintUI.Docs.nav_related()
          |> Enum.filter(&MapSet.member?(name_set, &1))

        {name, children}
      end)

    nested =
      children_by_parent
      |> Map.values()
      |> List.flatten()
      |> MapSet.new()

    for name <- names, not MapSet.member?(nested, name) do
      component_page(name, children_by_parent, [])
    end
  end

  defp component_page(name, children_by_parent, ancestors) do
    children =
      children_by_parent
      |> Map.get(name, [])
      |> Enum.reject(&(&1 == name or &1 in ancestors))
      |> Enum.map(&component_page(&1, children_by_parent, [name | ancestors]))

    %{
      id: name,
      name: name,
      label: humanize(name),
      path: "/components/#{name}",
      children: children
    }
  end

  # Sub-components, one that only renders inside a parent,
  # stay out of the components page listing.
  @sub_components [
    :accordion_item,
    :breadcrumbs_item,
    :dropdown_group,
    :dropdown_header,
    :dropdown_item,
    :dropdown_separator,
    :dropdown_sub,
    :navbar_item,
    :navbar_menu,
    :navbar_menu_item,
    :navlist_group,
    :navlist_item
  ]

  @doc """
  Returns the components that only render inside a parent component.

  The components catalog hides them; the sidebar still nests them under their
  parent. This is docs information architecture rather than component metadata,
  so the components stay unaware of it. `NavTest` asserts every entry is nested
  under a parent in the sidebar, so a re-parented component cannot stay here
  unnoticed.
  """
  def sub_components, do: @sub_components

  @doc """
  Returns true when the components catalog hides the component.
  """
  def sub_component?(component), do: component in @sub_components

  @doc """
  Fetches a section by id.
  """
  def get!(id) when is_atom(id) do
    Enum.find(sections(), &(&1.id == id)) ||
      raise ArgumentError, "unknown docs section #{inspect(id)}"
  end

  @doc """
  Returns the path a section's bar link points at.

  Most sections link to their first page; the Components section links to its
  landing page so the section switcher does not jump straight into a component.
  """
  def first_page_path(%{id: :components} = section), do: section_path(section)

  def first_page_path(%{id: :templates} = section), do: section_path(section)

  def first_page_path(%{groups: [%{pages: [%{path: path} | _]} | _]}), do: path

  @doc """
  Returns the breadcrumb trail for a page as `[%{label: label, path: path}]`.

  Every crumb points at a LiveView route, not a section-root redirect, so
  clicking one keeps the current LiveView session alive.
  """
  def breadcrumbs(section_id, page_id \\ nil)

  def breadcrumbs(:templates, nil), do: []

  def breadcrumbs(:templates, page_id) do
    page =
      get!(:templates).groups
      |> Enum.flat_map(& &1.pages)
      |> Enum.find(&(&1.id == page_id))

    [%{label: "Templates", path: "/templates"}] ++
      if page, do: [%{label: page.label, path: page.path}], else: []
  end

  def breadcrumbs(section_id, page_id) do
    section = get!(section_id)
    [%{label: section.label, path: first_page_path(section)} | group_crumbs(section, page_id)]
  end

  defp section_path(section) do
    "/" <> (section.id |> Atom.to_string() |> String.replace("_", "-"))
  end

  defp group_crumbs(%{id: :components} = section, page_id) when not is_nil(page_id) do
    Enum.find_value(section.groups, [], fn group ->
      if Enum.any?(group.pages, &page_match?(&1, page_id)) do
        [%{label: group.label, path: "/components"}]
      end
    end)
  end

  defp group_crumbs(section, page_id) do
    Enum.find_value(section.groups, [], fn group ->
      case page_trail(group.pages, page_id) do
        nil ->
          nil

        trail ->
          first = List.first(group.pages)
          trail = if List.first(trail).id == first.id, do: tl(trail), else: trail

          [%{label: group.label, path: first.path} | Enum.map(trail, &crumb/1)]
      end
    end)
  end

  # The group crumb already stands in for the group's first page. Add any
  # deeper ancestors and the target, so a nested token page reads
  # Guides → Theming → Design Tokens → Borders.
  defp page_trail(pages, page_id) do
    Enum.find_value(pages, fn page ->
      cond do
        page.id == page_id ->
          [page]

        true ->
          case page_trail(Map.get(page, :children, []), page_id) do
            nil -> nil
            trail -> [page | trail]
          end
      end
    end)
  end

  defp crumb(page), do: %{label: page.label, path: page.path}

  defp page_match?(page, page_id) do
    page.id == page_id or
      Enum.any?(Map.get(page, :children, []), &page_match?(&1, page_id))
  end

  @doc """
  Returns the human-readable label for a `FlintUI.Meta` component type.
  """
  def type_label(type) do
    type
    |> Atom.to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
  end

  # Icons are keyed by component type, never by the display label: a type the
  # sidebar does not know about raises instead of silently sharing a default.
  @type_icons %{
    element: "lucide-blocks",
    typography: "lucide-type",
    layout: "lucide-panel-left",
    action: "lucide-mouse-pointer-click",
    form: "lucide-square-pen",
    feedback: "lucide-messages-square",
    navigation: "lucide-compass",
    overlay: "lucide-app-window",
    helper: "lucide-wrench"
  }

  @doc """
  Returns the Lucide icon for a `FlintUI.Meta` component type.

  Adding a type to `FlintUI.Meta` means adding its icon here; `NavTest` asserts
  every type is covered.
  """
  def type_icon(type), do: Map.fetch!(@type_icons, type)

  defp humanize(name) do
    name
    |> Atom.to_string()
    |> String.split("_")
    |> Enum.map_join(" ", &String.capitalize/1)
  end
end
