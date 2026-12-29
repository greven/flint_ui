defmodule FlintUI.Registry do
  @moduledoc """
  The registry of styled components.

  Each entry (see `FlintUI.Registry.Entry`) describes how a headless (base)
  FlintUI component is lifted into a styled component: the base module, the
  shared styling primitives it opts into, the extra attributes and slots it
  adds, the public CSS variables it exposes, and the theme tokens it consumes.
  Primitives (see `FlintUI.Registry.Primitive`) own reusable recipes such as
  the control shell and the field chrome.

  `FlintUI.Styled` compiles every entry into a component function at compile
  time, `mix flint.add` renders the same source when a user ejects a component,
  and the docs read from here too — the styled API has a single source of truth.
  """

  alias FlintUI.Registry.{Block, Entry, Primitive, Var}

  @primitives [
    %Primitive{
      name: :control,
      css: "primitives/control.css",
      marker: "data-control",
      doc:
        "Shared shell, variants, colors, sizes, shape, depth, and interaction treatment for button-like controls.",
      props: [
        :variant,
        :dashed,
        :color,
        :size,
        :radius,
        :pill,
        :square,
        :wide,
        :justify,
        :depth,
        :inset,
        :active_variant,
        :active_color
      ],
      blocks: [Block.control_size(), Block.radius()],
      vars: [
        Var.new(
          name: "--fl-control-color",
          default: "var(--fl-color-inverted)",
          doc: "The fill, the outline border, and the source for tinted surfaces and focus."
        ),
        Var.new(
          name: "--fl-control-color-content",
          default: "var(--fl-color-text-inverted)",
          doc: "The label color on a solid fill."
        ),
        Var.new(
          name: "--fl-control-text",
          default: "var(--fl-tone-text, var(--fl-control-color))",
          doc:
            "The label color on bordered, surface, outline, ghost, and link variants; it reads the role's `-text` token."
        ),
        Var.new(
          name: "--fl-control-soft-text",
          default: "var(--fl-tone-text, var(--fl-control-text))",
          doc: "The label color on soft and subtle variants, over their tinted surface."
        ),
        Var.new(
          name: "--fl-control-soft",
          default: "color-mix(in oklab, var(--fl-control-color) 10%, var(--fl-color-surface))",
          doc:
            "The tinted surface behind soft and subtle variants (soft paints it at half strength), and the base for the ghost, soft, and subtle interaction overlays."
        ),
        Var.new(
          name: "--fl-control-soft-border",
          default:
            "color-mix(in oklab, var(--fl-control-color) var(--fl-border-strength-soft), var(--fl-color-surface))",
          doc: "The border color for subtle and surface variants."
        ),
        Var.new(
          name: "--fl-control-surface",
          default: "color-mix(in oklab, var(--fl-color-surface) 50%, transparent)",
          doc:
            "The surface variant's neutral raised fill. Cards, overlays, toasts, and solid alerts publish `--fl-color-surface-raised` here for their descendants. Set it to give a surface button a different fill."
        ),
        Var.new(
          name: "--fl-control-surface-border",
          default: "var(--fl-control-soft-border)",
          doc:
            "The surface variant's border on a neutral raised surface. Neutral raised surfaces set it to `initial` so an inherited tinted edge does not leak through."
        ),
        Var.new(
          name: "--fl-control-surface-text",
          default: "var(--fl-control-text)",
          doc:
            "The surface variant's label on a neutral raised surface. Neutral raised surfaces set it to `initial` so an inherited tinted label does not leak through."
        ),
        Var.new(
          name: "--fl-control-tinted",
          default: "var(--fl-control-soft)",
          doc:
            "The elevated tint a tinted surface publishes for filled controls. The surface, soft, and subtle variants paint it at their own strength; a soft alert fills it from `--fl-alert-soft-elevated` and a soft or outline toast derives the same step."
        ),
        Var.new(
          name: "--fl-control-tinted-border",
          default: "var(--fl-control-soft-border)",
          doc:
            "The matching edge for filled controls on a tinted surface. A soft alert publishes its soft border here."
        ),
        Var.new(
          name: "--fl-control-tinted-text",
          default: "var(--fl-control-soft-text)",
          doc:
            "The on-soft label for filled controls on a tinted surface. A soft alert publishes its label color here so the text keeps AA on the elevated tint."
        ),
        Var.new(
          name: "--fl-control-active-color",
          default: "var(--fl-control-color)",
          doc: "The fill, border, and tint source while a stateful control is on."
        ),
        Var.new(
          name: "--fl-control-active-color-content",
          default: "var(--fl-control-color-content)",
          doc: "The label color on a solid fill while a stateful control is on."
        ),
        Var.new(
          name: "--fl-control-active-text",
          default: "var(--fl-active-tone-text, var(--fl-control-text))",
          doc: "The label color on non-solid variants while a stateful control is on."
        ),
        Var.new(
          name: "--fl-control-active-soft-text",
          default: "var(--fl-active-tone-text, var(--fl-control-active-text))",
          doc: "The label color on soft and subtle variants while a stateful control is on."
        ),
        Var.new(
          name: "--fl-control-active-soft",
          default: "var(--fl-control-soft)",
          doc:
            "The tinted surface and the base for the ghost, soft, and subtle interaction overlays while a stateful control is on."
        ),
        Var.new(
          name: "--fl-control-active-soft-border",
          default: "var(--fl-control-soft-border)",
          doc: "The subtle and surface border while a stateful control is on."
        )
      ]
    },
    %Primitive{
      name: :field,
      css: "primitives/field.css",
      marker: "data-field",
      doc:
        "Shared box chrome, variants, sizing, states, label layout, and supporting typography for text-entry fields.",
      props: [:variant, :size, :radius],
      blocks: [Block.field_size(), Block.radius()],
      vars: [
        Var.new(
          name: "--fl-field-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The neutral fill fields read. In dark mode, raised surfaces publish a translucent `--fl-color-surface-raised` step here for their descendants; set it to change the field fill inside a surface."
        ),
        Var.new(
          name: "--fl-field-fill",
          default: "var(--fl-field-surface, var(--fl-color-surface))",
          doc:
            "The field box background. It follows `--fl-field-surface`, so fields inside a raised surface lift with it."
        ),
        Var.new(
          name: "--fl-field-border",
          default: "var(--fl-color-border-control)",
          doc:
            "The field box border color at rest. It matches the neutral surface edge used by buttons and toggles."
        ),
        Var.new(
          name: "--fl-field-placeholder",
          default: "var(--fl-color-text-dimmed)",
          doc: "The placeholder text color."
        ),
        Var.new(
          name: "--fl-field-shadow",
          default: "var(--fl-shadow-base)",
          doc: "The drop shadow under the field box. Set to `none` for a flat field."
        )
      ]
    },
    %Primitive{
      name: :typography,
      css: "primitives/typography.css",
      marker: "data-typography",
      doc: "Shared type scale, ink tiers, weight, and alignment for text components.",
      props: [:size, :color, :weight, :align],
      blocks: [
        Block.new(
          prop: :size,
          values: ~w(xs sm md lg xl 2xl 3xl 4xl 5xl 6xl),
          label: "size",
          rules: [
            %{
              selector: ~s([{marker}][data-size="{value}"]),
              declarations: [
                {"font-size", "var(--fl-font-size-{value})"},
                {"line-height", "var(--fl-line-height-{value})"},
                {"letter-spacing", "var(--fl-font-tracking-tight)"}
              ]
            }
          ],
          overrides: %{
            "xs" => [{"letter-spacing", nil}],
            "sm" => [{"letter-spacing", nil}],
            "md" => [{"letter-spacing", nil}],
            "lg" => [{"letter-spacing", nil}],
            "xl" => [{"letter-spacing", nil}],
            "2xl" => [{"letter-spacing", nil}],
            "3xl" => [{"letter-spacing", nil}],
            "5xl" => [{"letter-spacing", "var(--fl-font-tracking-tighter)"}],
            "6xl" => [{"letter-spacing", "var(--fl-font-tracking-tighter)"}]
          }
        ),
        Block.new(
          prop: :color,
          values: ~w(default highlighted toned muted dimmed inverted),
          label: "color",
          rules: [
            %{
              selector: ~s([{marker}][data-color="{value}"]),
              declarations: [{"--fl-typography-color", "var(--fl-color-text-{value})"}]
            }
          ],
          overrides: %{"default" => [{"--fl-typography-color", "var(--fl-color-text)"}]}
        ),
        Block.new(
          prop: :weight,
          values: ~w(thin extralight light normal medium semibold bold extrabold black),
          label: "weight",
          rules: [
            %{
              selector: ~s([{marker}][data-weight="{value}"]),
              declarations: [{"font-weight", "var(--fl-font-weight-{value})"}]
            }
          ]
        ),
        Block.new(
          prop: :align,
          values: ~w(start center end justify),
          label: "align",
          rules: [
            %{
              selector: ~s([{marker}][data-align="{value}"]),
              declarations: [{"text-align", "{value}"}]
            }
          ]
        )
      ],
      vars: [
        Var.new(
          name: "--fl-typography-color",
          default: "var(--fl-color-text)",
          doc:
            "The text ink. A color role resolves it from the theme, and a raw color writes it inline."
        )
      ]
    },
    %Primitive{
      name: :elevation,
      css: "primitives/elevation.css",
      marker: "data-elevation",
      doc:
        "Shared trim and layered elevation for raised surfaces. The same composition backs `.fl-surface`, which only applies it from the utility layer.",
      vars: [
        Var.new(
          name: "--fl-elevation-level",
          default: "2",
          doc:
            "The elevation step. Level 1 is the flattest; each step scales the three drop shadows by `--fl-elevation-step`."
        ),
        Var.new(
          name: "--fl-elevation-step",
          default: "0.4",
          doc: "How much each level adds to the drop-shadow scale."
        ),
        Var.new(
          name: "--fl-elevation-border",
          default: "var(--fl-color-border)",
          doc:
            "The inner 1px border. It follows the chrome border ladder; point it at `--fl-color-border-strong`, `--fl-color-border-subtle`, or a hue for a different edge."
        ),
        Var.new(
          name: "--fl-elevation-highlight",
          default: "rgb(255 255 255 / 7%)",
          doc: "The inner top highlight that catches the light on the surface edge."
        ),
        Var.new(
          name: "--fl-elevation-ring",
          default: "light-dark(transparent, rgb(0 0 0 / 40%))",
          doc:
            "The outer 1px ring. It is transparent in light and darkens the edge in dark so the surface separates from the deep page."
        ),
        Var.new(
          name: "--fl-elevation-shadow-color",
          default: "light-dark(rgb(0 0 0 / 5%), rgb(0 0 0 / 32%))",
          doc: "The color the three drop shadows are built from."
        ),
        Var.new(
          name: "--fl-elevation-fill",
          default: "var(--fl-color-surface)",
          doc: "The fill the surface paints; components with their own fill override it."
        )
      ]
    }
  ]

  @modules [
    FlintUI.Registry.Accordion,
    FlintUI.Registry.AccordionItem,
    FlintUI.Registry.Alert,
    FlintUI.Registry.Avatar,
    FlintUI.Registry.AvatarGroup,
    FlintUI.Registry.Badge,
    FlintUI.Registry.Breadcrumbs,
    FlintUI.Registry.BreadcrumbsItem,
    FlintUI.Registry.Button,
    FlintUI.Registry.Calendar,
    FlintUI.Registry.Card,
    FlintUI.Registry.Checkbox,
    FlintUI.Registry.CheckboxGroup,
    FlintUI.Registry.CloseButton,
    FlintUI.Registry.Cluster,
    FlintUI.Registry.Collapsible,
    FlintUI.Registry.ColorSwatch,
    FlintUI.Registry.Container,
    FlintUI.Registry.CopyButton,
    FlintUI.Registry.DataList,
    FlintUI.Registry.DataListItem,
    FlintUI.Registry.Date,
    FlintUI.Registry.DatePicker,
    FlintUI.Registry.Drawer,
    FlintUI.Registry.Dropdown,
    FlintUI.Registry.DropdownGroup,
    FlintUI.Registry.DropdownHeader,
    FlintUI.Registry.DropdownItem,
    FlintUI.Registry.DropdownSeparator,
    FlintUI.Registry.DropdownSub,
    FlintUI.Registry.Empty,
    FlintUI.Registry.FieldGroup,
    FlintUI.Registry.FileUpload,
    FlintUI.Registry.Flag,
    FlintUI.Registry.Group,
    FlintUI.Registry.Header,
    FlintUI.Registry.Heading,
    FlintUI.Registry.Icon,
    FlintUI.Registry.Image,
    FlintUI.Registry.Indicator,
    FlintUI.Registry.Input,
    FlintUI.Registry.Intersect,
    FlintUI.Registry.Item,
    FlintUI.Registry.ItemGroup,
    FlintUI.Registry.Kbd,
    FlintUI.Registry.KnownDate,
    FlintUI.Registry.Label,
    FlintUI.Registry.List,
    FlintUI.Registry.Loading,
    FlintUI.Registry.LoadingText,
    FlintUI.Registry.MenuMark,
    FlintUI.Registry.Modal,
    FlintUI.Registry.Navbar,
    FlintUI.Registry.NavbarItem,
    FlintUI.Registry.NavbarMenu,
    FlintUI.Registry.NavbarMenuItem,
    FlintUI.Registry.Navlist,
    FlintUI.Registry.NavlistGroup,
    FlintUI.Registry.NavlistItem,
    FlintUI.Registry.Number,
    FlintUI.Registry.NumberInput,
    FlintUI.Registry.PageContent,
    FlintUI.Registry.PageHeader,
    FlintUI.Registry.PageSection,
    FlintUI.Registry.Pagination,
    FlintUI.Registry.PinInput,
    FlintUI.Registry.Popover,
    FlintUI.Registry.Progress,
    FlintUI.Registry.ProgressGroup,
    FlintUI.Registry.ProgressRing,
    FlintUI.Registry.Prose,
    FlintUI.Registry.Radio,
    FlintUI.Registry.RadioGroup,
    FlintUI.Registry.RelativeTime,
    FlintUI.Registry.ScrollArea,
    FlintUI.Registry.Select,
    FlintUI.Registry.Separator,
    FlintUI.Registry.Shell,
    FlintUI.Registry.Skeleton,
    FlintUI.Registry.Slider,
    FlintUI.Registry.Stack,
    FlintUI.Registry.Switch,
    FlintUI.Registry.SwitchGroup,
    FlintUI.Registry.Table,
    FlintUI.Registry.Tabs,
    FlintUI.Registry.Text,
    FlintUI.Registry.Textarea,
    FlintUI.Registry.Timeline,
    FlintUI.Registry.TimelineItem,
    FlintUI.Registry.Toast,
    FlintUI.Registry.Toaster,
    FlintUI.Registry.Toggle,
    FlintUI.Registry.ToggleGroup,
    FlintUI.Registry.Tooltip
  ]

  @doc """
  Returns every registered styled entry.
  """
  def entries, do: Enum.map(@modules, & &1.entry())

  @doc """
  Returns every registered styling primitive.
  """
  def primitives, do: @primitives

  @doc """
  Returns the primitive with the given name, or `nil`.
  """
  def get_primitive(name) when is_atom(name) do
    Enum.find(primitives(), &(&1.name == name))
  end

  @doc """
  Returns the names of the registered primitives.
  """
  def primitive_names, do: Enum.map(primitives(), & &1.name)

  @doc """
  Returns the entry for a component name, or `nil`.
  """
  def get(name) when is_atom(name) do
    Enum.find(entries(), &(&1.name == name))
  end

  @doc """
  Returns the names of the registered styled components.
  """
  def names, do: Enum.map(entries(), & &1.name)

  @doc """
  Validates every primitive and entry and returns `:ok` or `{:error, reason}`.
  """
  def validate_all do
    primitives()
    |> Enum.reduce_while(:ok, fn primitive, :ok ->
      case validate_primitive(primitive) do
        :ok -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
    |> case do
      :ok ->
        Enum.reduce_while(entries(), :ok, fn entry, :ok ->
          case validate(entry) do
            :ok -> {:cont, :ok}
            error -> {:halt, error}
          end
        end)

      error ->
        error
    end
  end

  @doc """
  Validates a single primitive.
  """
  def validate_primitive(%Primitive{} = primitive) do
    cond do
      primitive.css in [nil, ""] ->
        {:error, {:missing_primitive_css, primitive.name}}

      not is_binary(primitive.marker) or
          not Regex.match?(~r/^data-[a-z0-9_-]+$/, primitive.marker) ->
        {:error, {:invalid_primitive_marker, primitive.name, primitive.marker}}

      true ->
        :ok
    end
  end

  @doc """
  Validates a single entry.
  """
  def validate(%Entry{} = entry) do
    expected = FlintUI.API.component_module(entry.name)

    cond do
      entry.base != expected ->
        {:error, {:base_mismatch, entry.name, entry.base, expected}}

      entry.target in [nil, ""] ->
        {:error, {:missing_target, entry.name}}

      entry.css in [nil, ""] and entry.primitives == [] ->
        {:error, {:missing_style, entry.name}}

      Entry.unknown_primitives(entry) != [] ->
        {:error, {:unknown_primitive, entry.name, Entry.unknown_primitives(entry)}}

      Entry.unowned_primitive_props(entry) != [] ->
        {:error, {:unowned_primitive_prop, entry.name, Entry.unowned_primitive_props(entry)}}

      custom_color_without_vars?(entry) ->
        {:error, {:missing_color_vars, entry.name}}

      active_color_without_vars?(entry) ->
        {:error, {:missing_active_color_vars, entry.name}}

      invalid_relations(entry) != [] ->
        {:error, {:unknown_relation, entry.name, invalid_relations(entry)}}

      true ->
        :ok
    end
  end

  defp invalid_relations(entry) do
    components = FlintUI.Base.components()

    (Entry.related(entry) ++ Entry.dependencies(entry))
    |> Enum.reject(&(&1 in components and &1 != entry.name))
    |> Enum.uniq()
  end

  defp custom_color_without_vars?(entry) do
    case Entry.prop(entry, :color) do
      %{allow_custom: true} -> entry.color_vars == []
      _ -> false
    end
  end

  # An active color is only actionable when the wrapper knows where to write a
  # raw value and what to do with the "follow the base color" sentinel.
  defp active_color_without_vars?(entry) do
    case entry.active_color do
      %{prop: prop, vars: [_ | _]} ->
        case Entry.prop(entry, prop) do
          %{allow_custom: true} -> false
          _ -> true
        end

      nil ->
        false

      _ ->
        true
    end
  end
end
