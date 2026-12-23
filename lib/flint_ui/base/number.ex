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

  Use `FlintUI.Format.number/2` when you need the same string without rendering
  the component, such as in a flash message, a CSV cell, or a test.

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

  Run a ticker again with `FlintUI.Base.replay_number/2` (or push the `replay`
  command from a LiveView socket). Only a ticker listens; a roll waits for the
  next value change:

      <button phx-click={FlintUI.Base.replay_number("revenue")}>Replay</button>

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

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "number", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The inline element that carries the formatted number."
        },
        %{
          name: "[data-value]",
          value: "string",
          doc: "The machine-readable numeric value, before formatting."
        },
        %{
          name: "lang",
          value: "string",
          doc:
            "The locale passed to the formatter, when `locale` is set. A `lang` attribute from the global attributes is used when it is not."
        },
        %{name: "id", value: "string", doc: "The element id. Required when `animate` is set."},
        %{
          name: "phx-hook",
          value: "FlintUI.Number",
          doc: "The JS hook that animates the value. Omitted without `animate`."
        },
        %{
          name: "[data-animate]",
          value: "ticker | roll",
          doc: "The animation mode, absent when the number is static."
        },
        %{
          name: "[data-format]",
          value: "string",
          doc: "The resolved format, read by the hook for in-between frames."
        },
        %{
          name: "[data-currency]",
          value: "string",
          doc: "The ISO currency code, when `format` is `currency`."
        },
        %{
          name: "[data-currency-display]",
          value: "symbol | code | name | narrow_symbol",
          doc: "The currency label display, when `format` is `currency`."
        },
        %{
          name: "[data-minimum-fraction-digits]",
          value: "integer",
          doc: "The explicit minimum fraction digits, when set."
        },
        %{
          name: "[data-maximum-fraction-digits]",
          value: "integer",
          doc: "The explicit maximum fraction digits, when set."
        },
        %{
          name: "[data-use-grouping]",
          value: "\"false\"",
          doc: "Present when thousands grouping is off."
        },
        %{name: "[data-sign-display]", value: "string", doc: "The sign rule, absent for `auto`."},
        %{name: "[data-locale]", value: "string", doc: "The locale, when one is set."},
        %{
          name: "[data-duration]",
          value: "integer",
          doc: "The animation duration in milliseconds, when animating."
        },
        %{
          name: "[data-delay]",
          value: "integer",
          doc: "The ticker delay in milliseconds, when animating."
        },
        %{
          name: "[data-start-value]",
          value: "string",
          doc: "The value a ticker counts from, when animating."
        },
        %{
          name: "[data-animated]",
          value: "boolean",
          doc:
            "Present once the hook owns the visual layer; the server-rendered value stays for assistive technology."
        },
        %{
          name: "[data-animating]",
          value: "boolean",
          doc: "Present while a ticker or roll is running."
        }
      ],
      value: [
        %{
          name: "[data-part]",
          value: "value",
          doc:
            "The server-rendered formatted value. It is the accessible text and stays in the document while the visual layer animates."
        }
      ],
      visual: [
        %{
          name: "[data-part]",
          value: "visual",
          doc: "The animated copy of the value. Rendered only when `animate` is set."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The animated digits are decorative; the value part carries the text."
        }
      ]
    ],
    states: [
      {"animated",
       attr: "[data-animated]",
       doc: "The hook renders the visual layer and the server value is visually hidden."},
      {"animating", attr: "[data-animating]", doc: "A ticker or roll is running."}
    ]
  ]

  alias FlintUI.Format.Number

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
  def commands do
    [
      %Meta.Command{
        name: "replay",
        doc: "Replays a ticker animation."
      }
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
  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        default: nil,
        doc:
          "Unique DOM id. Required when `animate` is set, because the hook attaches to the element by id."
      },
      %{
        name: :value,
        type: :any,
        required: true,
        doc:
          "The number to render: an integer, a float, or a numeric string. Percent values are fractions, so `0.42` is `42%`."
      },
      %{
        name: :format,
        type: :string,
        values: ~w(decimal currency percent),
        default: "decimal",
        doc:
          "The shape of the number: grouped decimals, a currency amount, or a percentage of a fraction."
      },
      %{
        name: :currency,
        type: :string,
        default: nil,
        doc:
          "The ISO 4217 currency code, required when `format` is `currency`. Its minor unit decides the fraction digits."
      },
      %{
        name: :currency_display,
        type: :string,
        values: ~w(symbol code name narrow_symbol),
        default: "symbol",
        doc:
          "How the currency is labelled. The built-in formatter supports `symbol` and `code`; `name` and `narrow_symbol` fall back to the code unless a formatter is configured."
      },
      %{
        name: :minimum_fraction_digits,
        type: :integer,
        default: nil,
        doc:
          "The minimum fraction digits, overriding the format's default. Trailing zeros are added to reach it."
      },
      %{
        name: :maximum_fraction_digits,
        type: :integer,
        default: nil,
        doc:
          "The maximum fraction digits, overriding the format's default. The value is rounded to fit."
      },
      %{
        name: :use_grouping,
        type: :boolean,
        default: true,
        doc: "Whether thousands are separated, following the locale's grouping."
      },
      %{
        name: :sign_display,
        type: :string,
        values: ~w(auto always never except_zero),
        default: "auto",
        doc:
          "The sign rule: `auto` shows negatives, `always` shows every value, `never` hides the sign, and `except_zero` shows every non-zero value."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc:
          "The locale passed to a configured formatter and to the ticker's browser formatter, and rendered as `lang`. The built-in formatter is English and ignores it."
      },
      %{
        name: :animate,
        type: :string,
        default: nil,
        doc:
          "`ticker` counts up when the number scrolls into view; `roll` animates each digit when the value changes. Omit for a static number."
      },
      %{
        name: :duration,
        type: :integer,
        default: 800,
        doc: "The longest animation time in milliseconds."
      },
      %{
        name: :delay,
        type: :integer,
        default: 0,
        doc: "How long a ticker waits before counting, in milliseconds."
      },
      %{
        name: :start_value,
        type: :any,
        default: 0,
        doc: "The value a ticker counts from. Ignored by `roll` and static numbers."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the inline element."
      },
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML attributes, rendered on the root element."
      }
    ]
  )

  @impl true
  def render(assigns) do
    resolved = Number.resolve!(assigns.value, format_options!(assigns))
    animation = animation_options!(assigns)

    if animation.animate && is_nil(assigns.id) do
      raise ArgumentError,
            "expected id to be set when animate is #{inspect(Atom.to_string(animation.animate))}, " <>
              "because the FlintUI.Number hook attaches to the element by id"
    end

    text = Number.format_resolved!(resolved)

    rest = Map.get(assigns, :rest, %{})
    lang = resolved.locale || rest[:lang] || rest["lang"]
    rest = Map.drop(rest, [:lang, "lang"])

    root_attrs =
      %{
        "id" => assigns.id,
        "phx-hook" => if(animation.animate, do: "FlintUI.Number"),
        "lang" => lang,
        "data-value" => Number.number_string(resolved.value),
        "data-format" => Atom.to_string(resolved.format),
        "data-currency" => resolved.currency,
        "data-currency-display" => resolved.currency && Atom.to_string(resolved.currency_display),
        "data-minimum-fraction-digits" => resolved.minimum_fraction_digits,
        "data-maximum-fraction-digits" => resolved.maximum_fraction_digits,
        "data-use-grouping" => if(resolved.use_grouping, do: nil, else: "false"),
        "data-sign-display" =>
          if(resolved.sign_display == :auto,
            do: nil,
            else: Atom.to_string(resolved.sign_display)
          ),
        "data-locale" => resolved.locale,
        "data-animate" => animation.animate && Atom.to_string(animation.animate),
        "data-duration" => animation.animate && Integer.to_string(animation.duration),
        "data-delay" => animation.animate && Integer.to_string(animation.delay),
        "data-start-value" => animation.animate && Number.number_string(animation.start_value)
      }
      |> Enum.reject(fn {_name, value} -> is_nil(value) end)
      |> Map.new()

    assigns =
      assigns
      |> assign(:root_attrs, root_attrs)
      |> assign(:text, text)
      |> assign(:animated, not is_nil(animation.animate))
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

      <FlintUI.Base.button phx-click={FlintUI.Base.replay_number("revenue")}>Replay</FlintUI.Base.button>
  """
  def replay_number(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :number, id, :replay)
  end

  # Options

  defp format_options!(assigns) do
    [
      format: fetch_format!(assigns.format),
      currency: assigns.currency,
      currency_display: fetch_currency_display!(assigns.currency_display),
      minimum_fraction_digits: assigns.minimum_fraction_digits,
      maximum_fraction_digits: assigns.maximum_fraction_digits,
      use_grouping: assigns.use_grouping,
      sign_display: fetch_sign_display!(assigns.sign_display),
      locale: assigns.locale
    ]
  end

  defp animation_options!(assigns) do
    animate = fetch_animate!(assigns.animate)

    %{
      animate: animate,
      duration: positive_integer!(assigns.duration, :duration),
      delay: non_negative_integer!(assigns.delay, :delay),
      start_value: Number.normalize_value!(assigns.start_value, :start_value)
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
end
