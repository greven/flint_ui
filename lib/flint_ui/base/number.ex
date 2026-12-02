defmodule FlintUI.Base.Number do
  @moduledoc """
  Renders a number as locale-aware, grouped text, optionally counting or rolling
  into its value.

  A number is text first: the server formats the value once and renders it, so
  the markup is readable without JavaScript and search engines and assistive
  technology get a complete string.

      <.number value={1234.5} />
      <.number value={0.42} format="percent" />
      <.number value={@invoice.total} format="currency" currency="EUR" locale="de-DE" />

  `value` accepts an integer, a float, or a numeric string. A string is useful
  for money stored as a `Decimal`: pass `Decimal.to_string(amount)`. Percent
  values are fractions, so `0.42` renders `42%`; this matches the browser's
  `Intl.NumberFormat` and keeps the server and client in agreement.

  ## Formats

  `format` selects the shape of the number:

    * `decimal` (the default) groups thousands and keeps up to three fraction
      digits, trimming trailing zeros.
    * `currency` requires `currency` as an ISO 4217 code and uses that
      currency's fraction digits: two for most, none for `JPY` and `KRW`, three
      for `BHD` and `KWD`.
    * `percent` multiplies nothing: the value is already a fraction. It renders
      no fraction digits by default.

  `minimum_fraction_digits` and `maximum_fraction_digits` override the defaults
  for any format; the maximum rounds. `use_grouping` turns the thousands
  separator off. `sign_display` controls the sign: `auto` shows it only for
  negatives, `always` always shows it, `never` hides it, and `except_zero`
  shows it for every non-zero value.

  `currency_display` selects the currency label: `symbol` (the default) uses the
  symbol, `code` writes the ISO code, and `name` and `narrow_symbol` are passed
  to a configured formatter. The built-in formatter falls back to the code for
  those two because it ships no currency names.

  ## Formatter

  The built-in formatter is English and has no dependency. It uses a comma for
  grouping and a period for the decimal mark, and it knows the common currency
  symbols. It ignores `locale`, which is only rendered as `lang`.

  For another locale, or to match a CLDR library exactly, configure a formatter.
  It receives one map and returns a string or `{:ok, string}`:

      config :flint_ui, :number, {MyApp.Number, :format}

  The map contains `:value` (the parsed number), `:format` as `:decimal`,
  `:currency`, or `:percent`, `:currency` as an ISO code or `nil`,
  `:currency_display` as `:symbol`, `:code`, `:name`, or `:narrow_symbol`,
  `:minimum_fraction_digits` and `:maximum_fraction_digits` as integers or
  `nil`, `:use_grouping` as a boolean, `:sign_display` as `:auto`, `:always`,
  `:never`, or `:except_zero`, and `:locale` as the string passed to the
  component (or `nil`). The config also accepts `{module, function, args}` and
  a 1-arity function.

  With `localize`, the formatter is a thin adapter; see the Localize section of
  the docs for the mapping between the two option sets:

      defmodule MyApp.Number do
        def format(%{value: value, format: format, currency: currency} = opts) do
          options =
            [locale: opts.locale || "en", format: localize_format(format)]
            |> maybe_put(:currency, currency)
            |> maybe_put(:min_fractional_digits, opts.minimum_fraction_digits)
            |> maybe_put(:max_fractional_digits, opts.maximum_fraction_digits)
            |> maybe_put(:sign_display, opts.sign_display)

          case Localize.Number.to_string(value, options) do
            {:ok, string} -> string
            {:error, _reason} -> "—"
          end
        end

        defp localize_format(:decimal), do: :standard
        defp localize_format(:currency), do: :currency
        defp localize_format(:percent), do: :percent

        defp maybe_put(options, _key, nil), do: options
        defp maybe_put(options, key, value), do: Keyword.put(options, key, value)
      end

  ## Animation

  `animate` turns on motion:

    * `ticker` counts from `start_value` (default `0`) to `value` the first
      time the element scrolls into view. `duration` is the longest the count
      takes in milliseconds, and `delay` waits before it starts. Give the
      element an `id`; the hook needs one.
    * `roll` animates each digit when the rendered value changes, so a LiveView
      update rolls from the old text to the new one. It does not count up on
      first render.

  Both modes respect `prefers-reduced-motion`: the final value shows at once
  and the `fl:number:finish` event still fires. The server-rendered value stays
  the accessible text; the moving digits are decorative and hidden from
  assistive technology.

  A ticker formats its in-between frames in the browser with
  `Intl.NumberFormat`, seeded from the same options and `locale` (default
  `"en"`). The final frame always restores the server-rendered text. With a
  custom formatter, set `locale` so the frames agree, or use `roll`, which
  animates between the two server-rendered strings and needs no client
  formatting. Keep a ticker under about five seconds; WCAG asks for a pause
  control on longer motion, and this component does not render one.

  Dispatch `fl:number:replay` on the element to run a ticker again. Only a
  ticker listens; a roll waits for the next value change:

      <button phx-click={FlintUI.replay_number("revenue")}>Replay</button>

  Animation needs the component CSS from the generated theme. Without it the
  server value and the animated copy would both render.

  ## Accessibility

  The root is a plain inline element with the formatted value as its text, and
  `data-value` carries the machine-readable number. The animated copy is
  `aria-hidden`, so a screen reader reads the server-rendered value once and
  never the intermediate digits.

  The component is not a live region. When a value changes and the change
  matters, render a separate `role="status"` region for it; do not put the
  number itself in one, or every animation frame would be announced.

  ## Keyboard

  Number is not interactive and adds no keyboard behavior. It is never
  focusable.
  """

  use FlintUI.Component

  @formats %{"decimal" => :decimal, "currency" => :currency, "percent" => :percent}

  @currency_displays %{
    "symbol" => :symbol,
    "code" => :code,
    "name" => :name,
    "narrow_symbol" => :narrow_symbol
  }

  @sign_displays %{
    "auto" => :auto,
    "always" => :always,
    "never" => :never,
    "except_zero" => :except_zero
  }

  @animations %{"ticker" => :ticker, "roll" => :roll}

  # Currencies whose minor unit is not two digits. Everything else uses two.
  @currency_digits %{
    "BIF" => 0,
    "CLP" => 0,
    "DJF" => 0,
    "GNF" => 0,
    "ISK" => 0,
    "JPY" => 0,
    "KMF" => 0,
    "KRW" => 0,
    "PYG" => 0,
    "RWF" => 0,
    "UGX" => 0,
    "UYI" => 0,
    "VND" => 0,
    "VUV" => 0,
    "XAF" => 0,
    "XOF" => 0,
    "XPF" => 0,
    "BHD" => 3,
    "IQD" => 3,
    "JOD" => 3,
    "KWD" => 3,
    "LYD" => 3,
    "OMR" => 3,
    "TND" => 3
  }

  # Symbols the built-in English formatter knows. The ISO code is the fallback,
  # so an unknown currency still renders unambiguously.
  @currency_symbols %{
    "AED" => "د.إ",
    "ARS" => "AR$",
    "AUD" => "A$",
    "BGN" => "лв.",
    "BRL" => "R$",
    "CAD" => "CA$",
    "CHF" => "CHF",
    "CNY" => "CN¥",
    "CZK" => "Kč",
    "DKK" => "kr.",
    "EGP" => "E£",
    "EUR" => "€",
    "GBP" => "£",
    "HKD" => "HK$",
    "HUF" => "Ft",
    "IDR" => "Rp",
    "ILS" => "₪",
    "INR" => "₹",
    "JPY" => "¥",
    "KRW" => "₩",
    "MXN" => "MX$",
    "MYR" => "RM",
    "NGN" => "₦",
    "NOK" => "kr",
    "NZD" => "NZ$",
    "PHP" => "₱",
    "PLN" => "zł",
    "RUB" => "₽",
    "SAR" => "﷼",
    "SEK" => "kr",
    "SGD" => "S$",
    "THB" => "฿",
    "TRY" => "₺",
    "TWD" => "NT$",
    "UAH" => "₴",
    "USD" => "$",
    "VND" => "₫",
    "ZAR" => "R"
  }

  @max_fraction_digits 10

  @impl true
  def meta do
    %Meta{
      name: :number,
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
          value: "number",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The inline element that carries the formatted number."
        },
        %Meta.PartAttr{
          name: "data-value",
          value: "string",
          description: "The machine-readable numeric value, before formatting."
        },
        %Meta.PartAttr{
          name: "lang",
          value: "string",
          description:
            "The locale passed to the formatter, when `locale` is set. A `lang` attribute from the global attributes is used when it is not."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The element id. Required when `animate` is set."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.Number",
          description: "The JS hook that animates the value. Omitted without `animate`."
        },
        %Meta.PartAttr{
          name: "[data-animate]",
          value: "ticker | roll",
          description: "The animation mode, absent when the number is static."
        },
        %Meta.PartAttr{
          name: "[data-format]",
          value: "string",
          description: "The resolved format, read by the hook for in-between frames."
        },
        %Meta.PartAttr{
          name: "[data-currency]",
          value: "string",
          description: "The ISO currency code, when `format` is `currency`."
        },
        %Meta.PartAttr{
          name: "[data-minimum-fraction-digits]",
          value: "integer",
          description: "The explicit minimum fraction digits, when set."
        },
        %Meta.PartAttr{
          name: "[data-maximum-fraction-digits]",
          value: "integer",
          description: "The explicit maximum fraction digits, when set."
        },
        %Meta.PartAttr{
          name: "[data-use-grouping]",
          value: ~s("false"),
          description: "Present when thousands grouping is off."
        },
        %Meta.PartAttr{
          name: "[data-sign-display]",
          value: "string",
          description: "The sign rule, absent for `auto`."
        },
        %Meta.PartAttr{
          name: "[data-locale]",
          value: "string",
          description: "The locale, when one is set."
        },
        %Meta.PartAttr{
          name: "[data-duration]",
          value: "integer",
          description: "The animation duration in milliseconds, when animating."
        },
        %Meta.PartAttr{
          name: "[data-delay]",
          value: "integer",
          description: "The ticker delay in milliseconds, when animating."
        },
        %Meta.PartAttr{
          name: "[data-start-value]",
          value: "string",
          description: "The value a ticker counts from, when animating."
        },
        %Meta.PartAttr{
          name: "[data-animated]",
          value: "boolean",
          description:
            "Present once the hook owns the visual layer; the server-rendered value stays for assistive technology."
        },
        %Meta.PartAttr{
          name: "[data-animating]",
          value: "boolean",
          description: "Present while a ticker or roll is running."
        }
      ],
      value: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "value",
          description:
            "The server-rendered formatted value. It is the accessible text and stays in the document while the visual layer animates."
        }
      ],
      visual: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "visual",
          description: "The animated copy of the value. Rendered only when `animate` is set."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The animated digits are decorative; the value part carries the text."
        }
      ]
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:number:finish",
        source: :client,
        doc:
          "Dispatched on the root when a ticker or roll finishes, and immediately when reduced motion skips the animation. Bubbles. The event `detail` is a map with `value`."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "animated",
        description: "The hook renders the visual layer and the server value is visually hidden.",
        selector: ~s([data-element="number"][data-animated])
      },
      %Meta.State{
        name: "animating",
        description: "A ticker or roll is running.",
        selector: ~s([data-element="number"][data-animating])
      }
    ]
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "number",
        "data-part" => "root"
      },
      value: %{
        "data-part" => "value"
      },
      visual: %{
        "data-part" => "visual",
        "aria-hidden" => "true"
      }
    }
  end

  @doc false
  attr :id, :string,
    default: nil,
    doc:
      "Unique DOM id. Required when `animate` is set, because the hook attaches to the element by id."

  attr :value, :any,
    required: true,
    doc:
      "The number to render: an integer, a float, or a numeric string. Percent values are fractions, so `0.42` is `42%`."

  attr :format, :string,
    values: ~w(decimal currency percent),
    default: "decimal",
    doc:
      "The shape of the number: grouped decimals, a currency amount, or a percentage of a fraction."

  attr :currency, :string,
    default: nil,
    doc:
      "The ISO 4217 currency code, required when `format` is `currency`. Its minor unit decides the fraction digits."

  attr :currency_display, :string,
    values: ~w(symbol code name narrow_symbol),
    default: "symbol",
    doc:
      "How the currency is labelled. The built-in formatter supports `symbol` and `code`; `name` and `narrow_symbol` fall back to the code unless a formatter is configured."

  attr :minimum_fraction_digits, :integer,
    default: nil,
    doc:
      "The minimum fraction digits, overriding the format's default. Trailing zeros are added to reach it."

  attr :maximum_fraction_digits, :integer,
    default: nil,
    doc:
      "The maximum fraction digits, overriding the format's default. The value is rounded to fit."

  attr :use_grouping, :boolean,
    default: true,
    doc: "Whether thousands are separated, following the locale's grouping."

  attr :sign_display, :string,
    values: ~w(auto always never except_zero),
    default: "auto",
    doc:
      "The sign rule: `auto` shows negatives, `always` shows every value, `never` hides the sign, and `except_zero` shows every non-zero value."

  attr :locale, :string,
    default: nil,
    doc:
      "The locale passed to a configured formatter and to the ticker's browser formatter, and rendered as `lang`. The built-in formatter is English and ignores it."

  attr :animate, :string,
    default: nil,
    doc:
      "`ticker` counts up when the number scrolls into view; `roll` animates each digit when the value changes. Omit for a static number."

  attr :duration, :integer,
    default: 800,
    doc: "The longest animation time in milliseconds."

  attr :delay, :integer,
    default: 0,
    doc: "How long a ticker waits before counting, in milliseconds."

  attr :start_value, :any,
    default: 0,
    doc: "The value a ticker counts from. Ignored by `roll` and static numbers."

  attr :class, :any, default: nil, doc: "Additional classes for the inline element."

  attr :rest, :global, doc: "Additional HTML attributes, rendered on the root element."

  attr :flint_parts, :map, default: nil, doc: false

  @impl true
  def render(assigns) do
    value = normalize_value!(assigns.value, :value)
    opts = options!(assigns)

    if opts.animate && is_nil(assigns.id) do
      raise ArgumentError,
            "expected id to be set when animate is #{inspect(Atom.to_string(opts.animate))}, " <>
              "because the FlintUI.Number hook attaches to the element by id"
    end

    text = format!(value, opts)

    rest = Map.get(assigns, :rest, %{})
    lang = opts.locale || rest[:lang] || rest["lang"]
    rest = Map.drop(rest, [:lang, "lang"])

    root_attrs =
      %{
        "id" => assigns.id,
        "phx-hook" => if(opts.animate, do: "FlintUI.Number"),
        "lang" => lang,
        "data-value" => number_string(value),
        "data-format" => Atom.to_string(opts.format),
        "data-currency" => opts.currency,
        "data-currency-display" => opts.currency && Atom.to_string(opts.currency_display),
        "data-minimum-fraction-digits" => opts.minimum_fraction_digits,
        "data-maximum-fraction-digits" => opts.maximum_fraction_digits,
        "data-use-grouping" => if(opts.use_grouping, do: nil, else: "false"),
        "data-sign-display" =>
          if(opts.sign_display == :auto, do: nil, else: Atom.to_string(opts.sign_display)),
        "data-locale" => opts.locale,
        "data-animate" => opts.animate && Atom.to_string(opts.animate),
        "data-duration" => opts.animate && Integer.to_string(opts.duration),
        "data-delay" => opts.animate && Integer.to_string(opts.delay),
        "data-start-value" => opts.animate && number_string(opts.start_value)
      }
      |> Enum.reject(fn {_name, value} -> is_nil(value) end)
      |> Map.new()

    assigns =
      assigns
      |> assign(:root_attrs, root_attrs)
      |> assign(:text, text)
      |> assign(:animated, not is_nil(opts.animate))
      |> assign(:rest, rest)

    ~H"""
    <span {@rest} class={@class} {@flint_parts[:root]} {@root_attrs}>
      <span {@flint_parts[:value]}>{@text}</span>
      <span :if={@animated} {@flint_parts[:visual]}></span>
    </span>
    """
  end

  @doc """
  Replays a ticker with the given DOM id from a `Phoenix.LiveView.JS` command.

  Only a ticker listens; a roll waits for the next value change. The command
  targets the number root, so the element must carry an `animate="ticker"` and
  an `id`:

      <FlintUI.button phx-click={FlintUI.replay_number("revenue")}>Replay</FlintUI.button>
  """
  def replay_number(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:number:replay", to: "##{id}")
  end

  # Options

  defp options!(assigns) do
    format = fetch_format!(assigns.format)
    currency = currency!(assigns.currency, format)
    currency_display = fetch_currency_display!(assigns.currency_display)
    sign_display = fetch_sign_display!(assigns.sign_display)
    minimum = fraction_digits!(assigns.minimum_fraction_digits, :minimum_fraction_digits)
    maximum = fraction_digits!(assigns.maximum_fraction_digits, :maximum_fraction_digits)

    if minimum && maximum && minimum > maximum do
      raise ArgumentError,
            "expected minimum_fraction_digits to be less than or equal to " <>
              "maximum_fraction_digits, got: #{minimum} > #{maximum}"
    end

    animate = fetch_animate!(assigns.animate)

    %{
      format: format,
      currency: currency,
      currency_display: currency_display,
      minimum_fraction_digits: minimum,
      maximum_fraction_digits: maximum,
      use_grouping: assigns.use_grouping,
      sign_display: sign_display,
      locale: locale(assigns.locale),
      animate: animate,
      duration: positive_integer!(assigns.duration, :duration),
      delay: non_negative_integer!(assigns.delay, :delay),
      start_value: normalize_value!(assigns.start_value, :start_value)
    }
  end

  defp fetch_format!(value) do
    case Map.fetch(@formats, value) do
      {:ok, format} ->
        format

      :error ->
        raise ArgumentError,
              "expected format to be one of #{inspect(map_keys(@formats))}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp fetch_currency_display!(value) do
    case Map.fetch(@currency_displays, value) do
      {:ok, display} ->
        display

      :error ->
        raise ArgumentError,
              "expected currency_display to be one of #{inspect(map_keys(@currency_displays))}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp fetch_sign_display!(value) do
    case Map.fetch(@sign_displays, value) do
      {:ok, display} ->
        display

      :error ->
        raise ArgumentError,
              "expected sign_display to be one of #{inspect(map_keys(@sign_displays))}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp fetch_animate!(nil), do: nil
  defp fetch_animate!(""), do: nil

  defp fetch_animate!(value) do
    case Map.fetch(@animations, value) do
      {:ok, animate} ->
        animate

      :error ->
        raise ArgumentError,
              "expected animate to be one of #{inspect(map_keys(@animations))}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp map_keys(map), do: map |> Map.keys() |> Enum.sort()

  defp currency!(_currency, :decimal), do: nil
  defp currency!(_currency, :percent), do: nil

  defp currency!(currency, :currency) when is_binary(currency) do
    code = currency |> String.trim() |> String.upcase()

    if code =~ ~r/^[A-Z]{3}$/ do
      code
    else
      raise ArgumentError,
            "expected currency to be an ISO 4217 code when format is \"currency\", " <>
              "got: #{inspect(currency)}"
    end
  end

  defp currency!(currency, :currency) do
    raise ArgumentError,
          "expected currency to be an ISO 4217 code when format is \"currency\", " <>
            "got: #{inspect(currency)}"
  end

  defp fraction_digits!(nil, _name), do: nil

  defp fraction_digits!(value, _name)
       when is_integer(value) and value >= 0 and value <= @max_fraction_digits,
       do: value

  defp fraction_digits!(value, name) do
    raise ArgumentError,
          "expected #{inspect(name)} to be an integer from 0 to #{@max_fraction_digits}, " <>
            "got: #{inspect(value)}"
  end

  defp locale(nil), do: nil

  defp locale(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      locale -> locale
    end
  end

  defp locale(value) do
    raise ArgumentError, "expected locale to be a string, got: #{inspect(value)}"
  end

  defp positive_integer!(value, _name) when is_integer(value) and value > 0, do: value

  defp positive_integer!(value, name) do
    raise ArgumentError,
          "expected #{inspect(name)} to be a positive integer, got: #{inspect(value)}"
  end

  defp non_negative_integer!(value, _name) when is_integer(value) and value >= 0, do: value

  defp non_negative_integer!(value, name) do
    raise ArgumentError,
          "expected #{inspect(name)} to be a non-negative integer, got: #{inspect(value)}"
  end

  # Values

  defp normalize_value!(value, _name) when is_integer(value), do: value

  defp normalize_value!(value, _name) when is_float(value), do: value

  defp normalize_value!(value, name) when is_binary(value) do
    trimmed = String.trim(value)

    case Integer.parse(trimmed) do
      {number, ""} ->
        number

      _other ->
        case Float.parse(trimmed) do
          {number, ""} ->
            number

          _other ->
            raise ArgumentError, invalid_number_message(name, value)
        end
    end
  end

  defp normalize_value!(value, name) do
    raise ArgumentError, invalid_number_message(name, value)
  end

  defp invalid_number_message(name, value) do
    "expected #{inspect(name)} to be a number or a numeric string, got: #{inspect(value)}"
  end

  defp number_string(value) when is_integer(value), do: Integer.to_string(value)
  defp number_string(value) when is_float(value), do: Float.to_string(value)

  # Formatter

  @formatter_options [
    :format,
    :currency,
    :currency_display,
    :minimum_fraction_digits,
    :maximum_fraction_digits,
    :use_grouping,
    :sign_display,
    :locale
  ]

  defp format!(value, opts) do
    opts = opts |> Map.take(@formatter_options) |> Map.put(:value, value)

    case Application.get_env(:flint_ui, :number) do
      nil -> builtin(value, opts)
      config -> config |> apply_formatter(opts) |> normalize_string()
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
          "expected :number to be {module, function}, {module, function, args}, " <>
            "or a 1-arity function, got: #{inspect(config)}"
  end

  defp normalize_string(string) when is_binary(string), do: string
  defp normalize_string({:ok, string}) when is_binary(string), do: string

  defp normalize_string(other) do
    raise ArgumentError,
          "expected the :number formatter to return a string or {:ok, string}, " <>
            "got: #{inspect(other)}"
  end

  # Built-in English formatter

  defp builtin(value, opts) do
    {minimum, maximum} = precision(opts)
    factor = pow10(maximum)
    rounded = round(abs(value) * scale(opts.format) * factor)
    integer = div(rounded, factor)
    fraction = fraction_string(rem(rounded, factor), maximum, minimum)

    body =
      group(Integer.to_string(integer), opts.use_grouping) <>
        if(fraction == "", do: "", else: "." <> fraction)

    # Sign and zero-ness follow the rounded value, so a value that rounds away
    # to zero does not render "-0" or a sign for an empty result.
    signed = if value < 0, do: -rounded, else: rounded
    sign = sign(signed, opts.sign_display)

    case opts.format do
      :decimal -> sign <> body
      :percent -> sign <> body <> "%"
      :currency -> sign <> currency_label(opts) <> body
    end
  end

  defp precision(opts) do
    {default_minimum, default_maximum} = defaults(opts.format, opts.currency)

    case {opts.minimum_fraction_digits, opts.maximum_fraction_digits} do
      {nil, nil} -> {default_minimum, default_maximum}
      {minimum, nil} -> {minimum, max(default_maximum, minimum)}
      {nil, maximum} -> {min(default_minimum, maximum), maximum}
      {minimum, maximum} -> {minimum, maximum}
    end
  end

  defp defaults(:decimal, _currency), do: {0, 3}
  defp defaults(:percent, _currency), do: {0, 0}
  defp defaults(:currency, currency), do: {currency_digits(currency), currency_digits(currency)}

  defp currency_digits(currency), do: Map.get(@currency_digits, currency, 2)

  defp scale(:percent), do: 100
  defp scale(_format), do: 1

  defp pow10(0), do: 1
  defp pow10(digits), do: 10 * pow10(digits - 1)

  defp fraction_string(0, 0, _minimum), do: ""

  defp fraction_string(remainder, maximum, minimum) do
    remainder
    |> Integer.to_string()
    |> String.pad_leading(maximum, "0")
    |> trim_fraction(minimum)
  end

  # Trims trailing zeros but never below the minimum, and never touches a
  # leading zero that is part of the fraction (0.05 stays "05").
  defp trim_fraction(fraction, minimum) do
    if String.length(fraction) <= minimum do
      fraction
    else
      case String.trim_trailing(fraction, "0") do
        "" ->
          String.duplicate("0", minimum)

        trimmed ->
          if String.length(trimmed) < minimum do
            String.pad_trailing(trimmed, minimum, "0")
          else
            trimmed
          end
      end
    end
  end

  defp group(integer, true), do: group(integer)
  defp group(integer, false), do: integer

  defp group(integer) do
    integer
    |> String.reverse()
    |> String.codepoints()
    |> Enum.chunk_every(3)
    |> Enum.map_join(",", &Enum.join/1)
    |> String.reverse()
  end

  defp sign(value, :auto) when value < 0, do: "-"
  defp sign(value, :always) when value < 0, do: "-"
  defp sign(_value, :always), do: "+"
  defp sign(value, :except_zero) when value == 0, do: ""
  defp sign(value, :except_zero) when value < 0, do: "-"
  defp sign(_value, :except_zero), do: "+"
  defp sign(_value, _display), do: ""

  defp currency_label(opts) do
    case opts.currency_display do
      :symbol ->
        symbol = Map.get(@currency_symbols, opts.currency, opts.currency)
        symbol <> if(symbol =~ ~r/^[A-Za-z]/, do: " ", else: "")

      _code_or_name ->
        opts.currency <> " "
    end
  end
end
