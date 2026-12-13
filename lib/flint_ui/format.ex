defmodule FlintUI.Format do
  @moduledoc """
  Formats numbers, dates, and relative times outside a component.

  The helpers format on the server and render the result. Use this module when
  you need the same string without rendering a component: an email subject, a
  flash message, a page title, a CSV cell, a JSON payload, an `aria-label`, or a
  test assertion.

  The functions use the same formatter configuration as the components and
  return exactly the string a component would render:

      config :flint_ui, :number, {MyApp.Number, :format}
      config :flint_ui, :date, {MyApp.Date, :format}
      config :flint_ui, :relative_time, {MyApp.RelativeTime, :format}

  The built-in formatters are English and have no dependency. For another
  locale, or to match a CLDR library exactly, configure a formatter as each
  component documents. The configured formatter receives the same map the
  component would pass, so one adapter serves both paths.

  ## Examples

      FlintUI.Format.number(1234.5, format: :currency, currency: "EUR", locale: "de-DE")
      #=> "1.234,50 €" with a formatter configured

      FlintUI.Format.date(~D[2024-06-15], format: :long)
      #=> "June 15, 2024"

      FlintUI.Format.relative_time(
        ~U[2024-06-15 09:00:00Z],
        now: ~U[2024-06-15 12:00:00Z],
        format: :short
      )
      #=> "3 hr. ago"

  Use the component when the formatted value is the text on screen. The
  component owns the semantic element, the locale attribute, and any animation;
  this module is for every other surface. Do not pass a formatted string back
  to a component that formats its own value.

  Invalid options, values, or formatter configurations raise `ArgumentError`.
  A configured formatter may return a string or `{:ok, string}`; the functions
  unwrap the tuple. The formatter must decide how to handle a formatting error,
  such as returning a fallback string.
  """

  alias FlintUI.Format.{Date, Number, RelativeTime}

  @doc """
  Formats a number as locale-aware text.

  `value` accepts an integer, a float, or a numeric string. `opts` are the same
  options as `<.number>`:

    * `:format` - `:decimal` (default), `:currency`, or `:percent`
    * `:currency` - the ISO 4217 code, required for `:currency`
    * `:currency_display` - `:symbol` (default), `:code`, `:name`, or
      `:narrow_symbol`
    * `:minimum_fraction_digits` and `:maximum_fraction_digits` - integers from
      `0` to `10`, or `nil`
    * `:use_grouping` - a boolean, default `true`
    * `:sign_display` - `:auto` (default), `:always`, `:never`, or
      `:except_zero`
    * `:locale` - a BCP-47 string or `nil`

  Percent values are fractions: `0.42` is `42%`.
  """
  def number(value, opts \\ []), do: Number.format(value, opts)

  @doc """
  Formats a date as locale-aware text.

  `value` accepts a `Date`, `NaiveDateTime`, `DateTime`, or ISO 8601 string.
  For a timestamp, the visible date is the date the value already carries; the
  function never shifts zones. Shift the zone before calling when the display
  must follow a different zone.

  `opts` are the same options as `<.date>`:

    * `:format` - `:short`, `:medium` (default), `:long`, or `:full`
    * `:locale` - a BCP-47 string or `nil`

  The formatter receives the date part as a `Date`.
  """
  def date(value, opts \\ []), do: Date.format(value, opts)

  @doc """
  Formats a timestamp as a relative phrase.

  `at` accepts a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string.
  Naive values are treated as UTC, and a `Date` is midnight UTC.

  `opts` are the same options as `<.relative_time>`:

    * `:now` - the instant the phrase is relative to; defaults to
      `DateTime.utc_now()`
    * `:format` - `:long` (default), `:short`, or `:narrow`
    * `:numeric` - `:auto` (default) for named forms such as `"yesterday"`, or
      `:always`
    * `:locale` - a BCP-47 string or `nil`

  Pass `:now` for deterministic output in tests, reports, or any render that
  must not depend on the wall clock.
  """
  def relative_time(at, opts \\ []), do: RelativeTime.format(at, opts)
end
