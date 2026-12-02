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

  The map contains `:at` and `:now` as UTC `DateTime` structs, `:format` as
  `:long`, `:short`, or `:narrow`, `:numeric` as `:auto` or `:always`, and
  `:locale` as the string passed to the component (or `nil`). The config also
  accepts `{module, function, args}` and a 1-arity function.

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

  @formats %{"long" => :long, "short" => :short, "narrow" => :narrow}
  @numerics %{"auto" => :auto, "always" => :always}

  @unit_labels %{
    second: "second",
    minute: "minute",
    hour: "hour",
    day: "day",
    week: "week",
    month: "month",
    year: "year"
  }

  @short_labels %{
    second: "sec.",
    minute: "min.",
    hour: "hr.",
    day: "day",
    week: "wk.",
    month: "mo.",
    year: "yr."
  }

  @narrow_labels %{
    second: "s",
    minute: "m",
    hour: "h",
    day: "d",
    week: "w",
    month: "mo",
    year: "y"
  }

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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "relative_time",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The native `time` element that carries the timestamp and the phrase."
        },
        %Meta.PartAttr{
          name: "datetime",
          value: "string",
          description: "The canonical ISO 8601 timestamp derived from `at`."
        },
        %Meta.PartAttr{
          name: "lang",
          value: "string",
          description:
            "The locale passed to the formatter, when `locale` is set. A `lang` attribute from the global attributes is used when it is not."
        }
      ]
    ]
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

  attr :at, :any,
    required: true,
    doc:
      "The timestamp as a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string. Naive values are treated as UTC; a `Date` is midnight UTC."

  attr :now, :any,
    default: nil,
    doc:
      "The instant the phrase is relative to, as a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string. Defaults to `DateTime.utc_now()`; pass it for deterministic output."

  attr :format, :string,
    values: ~w(long short narrow),
    default: "long",
    doc:
      "The phrase style: `long` (`3 hours ago`), `short` (`3 hr. ago`), or `narrow` (`3h ago`)."

  attr :numeric, :string,
    values: ~w(auto always),
    default: "auto",
    doc:
      "`auto` uses named forms such as `yesterday` and `last week` where they exist; `always` always renders a number."

  attr :locale, :string,
    default: nil,
    doc:
      "The locale passed to a configured formatter and rendered as `lang`. The built-in formatter is English and ignores it."

  attr :class, :any, default: nil, doc: "Additional classes for the `time` element."

  attr :rest, :global, doc: "Additional HTML attributes, rendered on the `time` element."

  attr :flint_parts, :map, default: nil, doc: false

  @impl true
  def render(assigns) do
    at = normalize!(assigns.at, :at)

    now =
      if is_nil(assigns.now) do
        DateTime.utc_now()
      else
        normalize!(assigns.now, :now)
      end

    format = Map.fetch!(@formats, assigns.format)
    numeric = Map.fetch!(@numerics, assigns.numeric)
    phrase = phrase(at, now, format, numeric, assigns.locale)

    rest = Map.get(assigns, :rest, %{})
    lang = assigns.locale || rest[:lang] || rest["lang"]
    rest = Map.drop(rest, [:datetime, "datetime", :lang, "lang"])
    rest = if lang, do: Map.put(rest, :lang, lang), else: rest

    assigns =
      assigns
      |> assign(:datetime, DateTime.to_iso8601(at))
      |> assign(:phrase, phrase)
      |> assign(:rest, rest)

    ~H"""
    <time {@rest} class={@class} datetime={@datetime} {@flint_parts[:root]}>
      {@phrase}
    </time>
    """
  end

  # Formatter

  defp phrase(at, now, format, numeric, locale) do
    opts = %{at: at, now: now, format: format, numeric: numeric, locale: locale}

    case Application.get_env(:flint_ui, :relative_time) do
      nil -> builtin(at, now, format, numeric)
      config -> config |> apply_formatter(opts) |> normalize_phrase()
    end
  end

  defp apply_formatter({module, function}, opts)
       when is_atom(module) and is_atom(function) do
    apply(module, function, [opts])
  end

  defp apply_formatter({module, function, args}, opts)
       when is_atom(module) and is_atom(function) and is_list(args) do
    apply(module, function, [opts | args])
  end

  defp apply_formatter(function, opts) when is_function(function, 1) do
    function.(opts)
  end

  defp apply_formatter(config, _opts) do
    raise ArgumentError,
          "expected :relative_time to be {module, function}, {module, function, args}, " <>
            "or a 1-arity function, got: #{inspect(config)}"
  end

  defp normalize_phrase(phrase) when is_binary(phrase), do: phrase
  defp normalize_phrase({:ok, phrase}) when is_binary(phrase), do: phrase

  defp normalize_phrase(other) do
    raise ArgumentError,
          "expected the :relative_time formatter to return a string or {:ok, string}, " <>
            "got: #{inspect(other)}"
  end

  # Built-in English formatter

  defp builtin(at, now, format, numeric) do
    at
    |> DateTime.diff(now, :second)
    |> builtin_phrase(format, numeric)
  end

  defp builtin_phrase(0, _format, _numeric), do: "now"

  defp builtin_phrase(seconds, format, numeric) do
    {unit, count} = unit_and_count(abs(seconds))

    case named_form(unit, count, seconds, numeric) do
      nil -> compose(count, unit, format, seconds)
      phrase -> phrase
    end
  end

  defp unit_and_count(seconds) when seconds < 60, do: {:second, seconds}
  defp unit_and_count(seconds) when seconds < 3_600, do: {:minute, div(seconds, 60)}
  defp unit_and_count(seconds) when seconds < 86_400, do: {:hour, div(seconds, 3_600)}

  defp unit_and_count(seconds) when seconds < 604_800, do: {:day, div(seconds, 86_400)}

  defp unit_and_count(seconds) when seconds < 2_629_800,
    do: {:week, div(seconds, 604_800)}

  defp unit_and_count(seconds) when seconds < 31_557_600,
    do: {:month, div(seconds, 2_629_800)}

  defp unit_and_count(seconds), do: {:year, div(seconds, 31_557_600)}

  defp named_form(:day, 1, seconds, :auto) when seconds < 0, do: "yesterday"
  defp named_form(:day, 1, _seconds, :auto), do: "tomorrow"
  defp named_form(:week, 1, seconds, :auto) when seconds < 0, do: "last week"
  defp named_form(:week, 1, _seconds, :auto), do: "next week"
  defp named_form(:month, 1, seconds, :auto) when seconds < 0, do: "last month"
  defp named_form(:month, 1, _seconds, :auto), do: "next month"
  defp named_form(:year, 1, seconds, :auto) when seconds < 0, do: "last year"
  defp named_form(:year, 1, _seconds, :auto), do: "next year"
  defp named_form(_unit, _count, _seconds, _numeric), do: nil

  defp compose(count, unit, :narrow, seconds) do
    label = Map.fetch!(@narrow_labels, unit)

    if seconds > 0, do: "in #{count}#{label}", else: "#{count}#{label} ago"
  end

  defp compose(count, unit, format, seconds) do
    label =
      case format do
        :long -> pluralize(Map.fetch!(@unit_labels, unit), count)
        :short -> short_label(unit, count)
      end

    if seconds > 0, do: "in #{count} #{label}", else: "#{count} #{label} ago"
  end

  # The short form abbreviates every unit except the day, which has no
  # abbreviation and keeps its plural.
  defp short_label(:day, count), do: pluralize("day", count)
  defp short_label(unit, _count), do: Map.fetch!(@short_labels, unit)

  defp pluralize(label, 1), do: label
  defp pluralize(label, _count), do: label <> "s"

  # Date normalization

  defp normalize!(%DateTime{} = value, _attr), do: value

  defp normalize!(%NaiveDateTime{} = value, _attr) do
    DateTime.from_naive!(value, "Etc/UTC")
  end

  defp normalize!(%Date{} = value, _attr) do
    DateTime.new!(value, ~T[00:00:00], "Etc/UTC")
  end

  defp normalize!(value, attr) when is_binary(value) do
    value = String.trim(value)

    with {:error, _} <- DateTime.from_iso8601(value),
         {:error, _} <- NaiveDateTime.from_iso8601(value),
         {:error, _} <- Date.from_iso8601(value) do
      raise ArgumentError, invalid_message(attr, value)
    else
      {:ok, %DateTime{} = datetime, _offset} -> datetime
      {:ok, %NaiveDateTime{} = naive} -> DateTime.from_naive!(naive, "Etc/UTC")
      {:ok, %Date{} = date} -> DateTime.new!(date, ~T[00:00:00], "Etc/UTC")
    end
  end

  defp normalize!(value, attr), do: raise(ArgumentError, invalid_message(attr, value))

  defp invalid_message(attr, value) do
    "expected #{inspect(attr)} to be a DateTime, NaiveDateTime, Date, or ISO 8601 string, " <>
      "got: #{inspect(value)}"
  end
end
