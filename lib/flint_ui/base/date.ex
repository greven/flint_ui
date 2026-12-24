defmodule FlintUI.Base.Date do
  @moduledoc """
  Renders a date as locale-aware, formatted text.

  A date is text first: the server formats the value once and renders it inside
  a native `<time>` element, so the markup stays machine-readable without
  JavaScript.

      <.date value={@invoice.issued_at} />
      <.date value={~D[2024-06-15]} format="long" />
      <.date value={@post.published_at} format="full" locale="pt-BR" />

  `value` accepts a `Date`, `NaiveDateTime`, `DateTime`, or an ISO 8601 string.
  When the value carries a time, only its date part is rendered. `format`
  selects the style: `short`, `medium` (the default), `long`, or `full`.

  ## Time zones

  The component renders the date the value already carries. It never shifts
  zones. A `DateTime` uses its own time-zone fields, and an ISO 8601 string with
  an offset keeps the calendar date written in that offset. If a timestamp is
  stored in UTC and the display must follow another zone, shift it before
  passing it:

      <.date value={DateTime.shift_zone!(@event.starts_at, "Europe/Lisbon")} />

  ## Formatter

  The built-in formatter is English and uses Elixir's `Calendar.strftime/2`:

    * `short` renders `"6/15/24"`
    * `medium` renders `"Jun 15, 2024"`
    * `long` renders `"June 15, 2024"`
    * `full` renders `"Saturday, June 15, 2024"`

  For another locale, or to match a CLDR library exactly, configure a formatter.
  It receives one map and returns a string or `{:ok, string}`:

      config :flint_ui, :date, {MyApp.Date, :format}

  The map contains `:value` as a `Date`, `:format` as `:short`, `:medium`,
  `:long`, or `:full`, and `:locale` as the string passed to the component (or
  `nil`). The config also accepts `{module, function, args}` and a 1-arity
  function.

  With `localize`, the formatter is a thin adapter:

      defmodule MyApp.Date do
        def format(%{value: date, format: format, locale: locale}) do
          case Localize.Date.to_string(date, format: format, locale: locale || "en") do
            {:ok, string} -> string
            {:error, _reason} -> "—"
          end
        end
      end

  ## Formatting outside a component

  Use `FlintUI.Format.date/2` when the formatted date is not the text of a
  component, such as an email subject, a page title, or a CSV cell. It uses the
  same formatter and returns the same string.

  ## Accessibility

  The root is a native `<time>` with the canonical timestamp in `datetime`, so
  assistive technology and machines read the same instant. The formatted date
  is the element's text. `locale` also renders as `lang` on the root, which lets
  the browser and screen readers use the formatter's language.

  The component is not a live region and adds no keyboard behavior.

  ## Keyboard

  Date is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "date", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The native `time` element that carries the timestamp and the date."
        },
        %{
          name: "datetime",
          value: "string",
          doc: "The canonical ISO 8601 timestamp derived from `value`."
        },
        %{
          name: "lang",
          value: "string",
          doc: "The locale passed to the formatter, when `locale` is set. A `lang` attribute from
            the global attributes is used when it is not."
        }
      ]
    ]
  ]

  alias FlintUI.Format.Date

  @formats %{
    "short" => :short,
    "medium" => :medium,
    "long" => :long,
    "full" => :full
  }

  @impl true
  def meta do
    %Meta{
      name: :date,
      type: :helper,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "date",
        "data-part" => "root"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :value,
        type: :any,
        required: true,
        doc:
          "The date as a `Date`, `NaiveDateTime`, `DateTime`, or ISO 8601 string. Only the date part is rendered.
          The value's own time zone decides which date that is."
      },
      %{
        name: :format,
        type: :string,
        values: ~w(short medium long full),
        default: "medium",
        doc:
          "The date style: `short` (`6/15/24`), `medium` (`Jun 15, 2024`), `long` (`June 15, 2024`),
          or `full` (`Saturday, June 15, 2024`)."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc: "The locale passed to a configured formatter and rendered as `lang`.
          The built-in formatter is English and ignores it."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the `time` element."
      },
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML attributes, rendered on the `time` element."
      }
    ]
  )

  @impl true
  def render(assigns) do
    resolved =
      Date.resolve!(assigns.value,
        format: Map.fetch!(@formats, assigns.format),
        locale: assigns.locale
      )

    text = Date.format_resolved!(resolved)

    rest = Map.get(assigns, :rest, %{})
    lang = resolved.locale || rest[:lang] || rest["lang"]
    rest = Map.drop(rest, [:datetime, "datetime", :lang, "lang"])
    rest = if lang, do: Map.put(rest, :lang, lang), else: rest

    assigns =
      assigns
      |> assign(:datetime, resolved.iso)
      |> assign(:text, text)
      |> assign(:rest, rest)

    ~H"""
    <time {@rest} class={@class} datetime={@datetime} {@flint_parts[:root]}>{@text}</time>
    """
  end
end
