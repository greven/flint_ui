defmodule FlintUI.Base.RelativeTime do
  @moduledoc """
  Renders a timestamp as a human-readable relative phrase.

  Relative times turn a canonical timestamp into copy such as `"3 hours ago"`
  or `"in 2 days"`:

      <.relative_time at={@comment.inserted_at} />
      <.relative_time at="2024-06-15T09:00:00Z" />
      <.relative_time at={~D[2024-06-14]} now={~U[2024-06-15 12:00:00Z]} />

  The component is server-rendered. It renders a native `<time>` element with
  the canonical ISO 8601 timestamp in `datetime`, so the markup stays
  machine-readable while the phrase is computed once on the server. It does
  not update on its own; re-render the component as part of the host's normal
  render cycle.

  ## Dates

  `at` accepts a `DateTime`, `NaiveDateTime`, `Date`, or an ISO 8601 string.
  Naive values are treated as UTC, and a `Date` is midnight UTC. Strings must
  be ISO 8601; the component never accepts ambiguous formats such as
  `"03/04/2020"`.

  `now` is the instant the phrase is relative to. It defaults to
  `DateTime.utc_now()`; pass it for deterministic output in tests, reports, or
  any render that must not depend on the wall clock.

      <.relative_time
        at={@invoice.issued_at}
        now={~U[2024-06-15 12:00:00Z]}
      />

  ## Formatter

  The built-in formatter is English and has no dependency. It uses fixed unit
  boundaries (seconds, minutes, hours, days, weeks, months, years) and gives
  the largest whole unit: `"59 minutes ago"` becomes `"1 hour ago"` at the
  boundary. `format` selects `"long"`, `"short"`, or `"narrow"`, and `numeric`
  selects `"auto"` (the named forms `"yesterday"`, `"last week"`, and so on)
  or `"always"` (`"1 day ago"`).

  For any other locale, or to match a CLDR library exactly, configure a
  formatter. It receives one map and returns a string or `{:ok, string}`:

      config :flint_ui, :relative_time, {MyApp.RelativeTime, :format}

  The map contains `:at` and `:now` as `DateTime` structs (naive values and
  dates are treated as UTC), `:format` as `:long`, `:short`, or `:narrow`,
  `:numeric` as `:auto` or `:always`, and `:locale` as the string passed to the
  component (or `nil`). The config also accepts `{module, function, args}` and a
  1-arity function.

  With `localize`, the formatter is a thin adapter:

      defmodule MyApp.RelativeTime do
        def format(%{at: at, now: now, format: format, numeric: numeric, locale: locale}) do
          opts = [relative_to: now, format: localize_format(format), numeric: numeric]
          opts = if locale, do: [locale: locale | opts], else: opts

          case Localize.DateTime.Relative.to_string(at, opts) do
            {:ok, phrase} -> phrase
            {:error, _reason} -> "—"
          end
        end

        defp localize_format(:long), do: :standard
        defp localize_format(format), do: format
      end

  Use `FlintUI.Format.relative_time/2` when you need the same phrase without
  rendering the component, such as in an email subject or a page title.

  ## Accessibility

  The root is a native `<time>` with the timestamp in `datetime`, so assistive
  technology and machines read the same canonical instant. The phrase is the
  element's text. `locale` also renders as `lang` on the root, which lets the
  browser and screen readers use the formatter's language.

  The component is not a live region. Do not announce every timestamp; if a
  phrase changes and the change matters, render a separate `role="status"`
  region for the update.

  ## Keyboard

  Relative time is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "relative_time", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The native `time` element that carries the timestamp and the phrase."
        },
        %{
          name: "datetime",
          value: "string",
          doc: "The canonical ISO 8601 timestamp derived from `at`."
        },
        %{
          name: "lang",
          value: "string",
          doc: "The locale passed to the formatter, when `locale` is set. A `lang`
            attribute from the global attributes is used when it is not."
        }
      ]
    ]
  ]

  alias FlintUI.Format.RelativeTime

  @formats %{"long" => :long, "short" => :short, "narrow" => :narrow}
  @numerics %{"auto" => :auto, "always" => :always}

  @impl true
  def meta do
    %Meta{
      name: :relative_time,
      type: :helper,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "relative_time",
        "data-part" => "root"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :at,
        type: :any,
        required: true,
        doc: "The timestamp as a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string.
          Naive values are treated as UTC; a `Date` is midnight UTC."
      },
      %{
        name: :now,
        type: :any,
        default: nil,
        doc:
          "The instant the phrase is relative to, as a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string.
          Defaults to `DateTime.utc_now()`; pass it for deterministic output."
      },
      %{
        name: :format,
        type: :string,
        values: ~w(long short narrow),
        default: "long",
        doc:
          "The phrase style: `long` (`3 hours ago`), `short` (`3 hr. ago`), or `narrow` (`3h ago`)."
      },
      %{
        name: :numeric,
        type: :string,
        values: ~w(auto always),
        default: "auto",
        doc:
          "`auto` uses named forms such as `yesterday` and `last week` where they exist; `always` always renders a number."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc:
          "The locale passed to a configured formatter and rendered as `lang`. The built-in formatter is English and ignores it."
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
      RelativeTime.resolve!(assigns.at,
        now: assigns.now,
        format: Map.fetch!(@formats, assigns.format),
        numeric: Map.fetch!(@numerics, assigns.numeric),
        locale: assigns.locale
      )

    phrase = RelativeTime.format_resolved!(resolved)

    rest = Map.get(assigns, :rest, %{})
    lang = resolved.locale || rest[:lang] || rest["lang"]
    rest = Map.drop(rest, [:datetime, "datetime", :lang, "lang"])
    rest = if lang, do: Map.put(rest, :lang, lang), else: rest

    assigns =
      assigns
      |> assign(:datetime, DateTime.to_iso8601(resolved.at))
      |> assign(:phrase, phrase)
      |> assign(:rest, rest)

    ~H"""
    <time {@rest} class={@class} datetime={@datetime} {@flint_parts[:root]}>{@phrase}</time>
    """
  end
end
