defmodule FlintUIDocsWeb.Docs.Number do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :number

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet
  alias FlintUIDocsWeb.Markdown

  @sizes ~w(sm md lg xl 2xl 3xl 4xl)

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{
        tab: :styled,
        section: :usage,
        id: :basic,
        title: "Usage",
        controls: [
          %{key: :size, type: :select, default: "md", label: "Size"},
          %{key: :color, type: :select, default: "inherit", label: "Color"}
        ]
      },
      %{tab: :styled, section: :usage, id: :formats, title: "Formats"},
      %{tab: :styled, section: :usage, id: :ticker, title: "Ticker"},
      %{
        tab: :styled,
        section: :usage,
        id: :roll,
        title: "Roll",
        controls: [%{key: :value, type: :number, default: 1234, label: "Value"}]
      },
      %{
        tab: :styled,
        section: :examples,
        id: :localize,
        title: "Localize",
        group_title: "Examples"
      },
      %{
        tab: :styled,
        section: :examples,
        id: :outside,
        title: "Outside a Component",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~S|A number renders a formatted value on the server. `value` accepts an integer, a float, or a numeric string, and the root carries the
      machine-readable number in `data-value`. The built-in formatter is English; a configured formatter handles other locales|
    } />

    <.preview :let={props} {assigns} code={&basic_code/1}>
      <Components.number
        value={1234.5}
        size={size(props)}
        color={props.color}
      />
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :formats} = assigns) do
    ~H"""
    <.prose content={
      ~S|`format` selects the shape. `decimal` is the default, `currency` uses the ISO code's minor unit, and `percent` takes a fraction, so `0.42` is `42%`.
      `minimum_fraction_digits` and `maximum_fraction_digits` override the defaults, and `sign_display` controls the sign.|
    } />

    <.preview {assigns} code={formats_code()}>
      <div class="fl-stack fl-gap-sm">
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 6rem">decimal</span>
          <Components.number value={1234.5} size="xl" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 6rem">currency</span>
          <Components.number value={1234.5} format="currency" currency="USD" size="xl" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 6rem">percent</span>
          <Components.number value={0.42} format="percent" size="xl" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 6rem">sign</span>
          <Components.number value={42} sign_display="always" size="xl" color="success" />
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :ticker} = assigns) do
    ~H"""
    <.prose content={
      ~S|`animate="ticker"` counts from `start_value` to `value` the first time the number scrolls into view. Give it an `id`; the hook
      attaches to the element by id.`duration` is the longest the count takes, and `delay` waits before it starts.
      The server-rendered value stays the accessible text.|
    } />

    <.prose content={
      ~S|Use the Replay button in the corner, or dispatch `fl:number:replay` to the element, to count again. Only a ticker listens;
      a roll waits for the next value change.|
    } />

    <.preview {assigns} code={ticker_code()}>
      <:actions>
        <Components.button
          type="button"
          size="xs"
          variant="surface"
          depth={false}
          icon="lucide-rotate-ccw"
          phx-click={FlintUI.replay_number("docs-number-ticker")}
        >
          Replay
        </Components.button>
      </:actions>

      <Components.number
        id="docs-number-ticker"
        value={12_840}
        animate="ticker"
        duration={1400}
        size="3xl"
        color="primary"
      />
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :roll} = assigns) do
    ~H"""
    <.prose content={
      ~S|`animate="roll"` animates each digit when the rendered value changes. Change the value below; the server re-renders the number and the hook
      rolls the digits it already has, so no formatting happens in the browser. The first render is static.|
    } />

    <.preview :let={props} {assigns} code={&roll_code/1}>
      <Components.number
        id="docs-number-roll"
        value={roll_value(props)}
        animate="roll"
        size="3xl"
        color="success"
      />
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :localize} = assigns) do
    ~H"""
    <.prose content={
      ~S|The built-in formatter is English and has no dependency. For another locale, or to match CLDR exactly, configure `:number` with a module,
      function, or MFA. The formatter receives the parsed value, the resolved format, the currency code, the fraction-digit overrides,
      the grouping and sign rules, and the `locale`.|
    } />

    <.preview
      {assigns}
      preview_id={"#{@preview_id}-setup"}
      code={localize_code()}
      code_lang={:elixir}
      code_only
    />

    <.prose content={
      ~S|The adapter below maps the component's options onto `Localize.Number.to_string/2`. Localize calls the fraction-digit options `min_fractional_digits`
      and `max_fractional_digits`, and its `:standard` format is the plain decimal one. It accepts the ISO currency code as a string and the locale as a string, so the map passes through unchanged.|
    } />

    <.preview
      {assigns}
      preview_id={"#{@preview_id}-adapter"}
      code={config_code()}
      code_lang={:elixir}
      code_only
    />

    <.prose content={
      ~S|Ticker frames are formatted in the browser with `Intl.NumberFormat` seeded from the same options and `locale`, and the final frame restores the server text.
      With a custom formatter, set `locale` so the frames agree, or use `roll`, which animates between the two server-rendered strings and never formats in the browser.|
    } />

    <.preview {assigns} preview_id={"#{@preview_id}-usage"} code={localized_usage_code()} code_only />
    """
  end

  def render_section(%{section: :examples, id: :outside} = assigns) do
    ~H"""
    <Markdown.prose content="Use `FlintUI.Format.number/2` when the formatted number is not the text of a component, such as a flash message, a CSV cell, or a test assertion. It uses the same formatter and returns the same string." />

    <.preview {assigns} code={outside_code()} code_lang={:elixir} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.number value={1234.5} size="3xl" />
    """
  end

  defp size(%{size: value}) when value in @sizes, do: value
  defp size(_props), do: "md"

  defp roll_value(%{value: value}) when is_integer(value), do: value
  defp roll_value(_props), do: 1234

  defp basic_code(props) do
    Snippet.component(".number", [
      Snippet.attr("value", 1234.5),
      Snippet.attr("size", size(props), "md"),
      Snippet.attr("color", props.color, "inherit")
    ])
  end

  defp formats_code do
    """
    <.number value={1234.5} />
    <.number value={1234.5} format="currency" currency="USD" />
    <.number value={0.42} format="percent" />
    <.number value={42} sign_display="always" color="success" />
    """
  end

  defp ticker_code do
    Snippet.component(".number", [
      ~s(id="revenue"),
      Snippet.attr("value", 12_840),
      ~s(animate="ticker"),
      Snippet.attr("duration", 1400, 800)
    ])
  end

  defp roll_code(props) do
    Snippet.component(".number", [
      ~s(id="total"),
      Snippet.attr("value", roll_value(props)),
      ~s(animate="roll")
    ])
  end

  defp localize_code do
    """
    # mix.exs
    defp deps do
      [
        # other deps
        {:localize, "~> 1.11"}
      ]
    end

    # config/config.exs
    config :flint_ui, :number, {MyApp.Number, :format}
    """
  end

  defp config_code do
    ~S'''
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
    '''
  end

  defp localized_usage_code do
    ~S'''
    <.number
      value={@invoice.total}
      format="currency"
      currency="EUR"
      locale="de-DE"
      size="2xl"
    />
    '''
  end

  defp outside_code do
    """
    subject = "Invoice " <> FlintUI.Format.number(invoice.total, format: :currency, currency: "EUR")
    csv = FlintUI.Format.number(invoice.total, format: :decimal)
    """
    |> String.trim()
  end
end
