defmodule FlintUIDocsWeb.Docs.Date do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :date

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Markdown

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{tab: :styled, section: :usage, id: :basic, title: "Usage"},
      %{tab: :styled, section: :usage, id: :format, title: "Formats"},
      %{tab: :styled, section: :usage, id: :time_zone, title: "Time zones"},
      %{
        tab: :styled,
        section: :examples,
        id: :formatter,
        title: "Configure a Formatter",
        group_title: "Examples"
      },
      %{
        tab: :styled,
        section: :examples,
        id: :outside,
        title: "Format Outside a Component",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <Markdown.prose content="A date renders an absolute calendar value as locale-aware text. The component uses a native `<time>` element with the canonical timestamp in `datetime`, so the markup stays machine-readable while the server formats the value once." />

    <Markdown.prose content="`value` accepts a `Date`, `NaiveDateTime`, `DateTime`, or ISO 8601 string. Use `date` for an absolute date; use `relative_time` when the phrase is relative to now." />

    <.preview {assigns} code={basic_code()}>
      <div class="fl-stack fl-gap-sm">
        <Components.date value={~D[2024-06-15]} />
        <Components.date value={~U[2024-06-15 09:00:00Z]} />
        <Components.date value="2024-06-15" />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :format} = assigns) do
    ~H"""
    <Markdown.prose content="`format` selects the style. The built-in formatter is English; a configured formatter receives the same style and locale." />

    <.preview
      {assigns}
      code={~S|<.date value={@invoice.issued_on} format="short" />
    <.date value={@invoice.issued_on} format="medium" />
    <.date value={@invoice.issued_on} format="long" />
    <.date value={@invoice.issued_on} format="full" />|}
    >
      <div class="fl-stack fl-gap-sm">
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 4rem">short</span>
          <Components.date value={~D[2024-06-15]} format="short" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 4rem">medium</span>
          <Components.date value={~D[2024-06-15]} format="medium" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 4rem">long</span>
          <Components.date value={~D[2024-06-15]} format="long" />
        </div>
        <div class="fl-cluster fl-gap-md">
          <span class="fl-text-xs fl-text-muted" style="inline-size: 4rem">full</span>
          <Components.date value={~D[2024-06-15]} format="full" />
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :time_zone} = assigns) do
    ~H"""
    <Markdown.prose content="The component never shifts zones. A `DateTime` uses its own time-zone fields, and an ISO 8601 string with an offset keeps the calendar date written in that offset. If a timestamp is stored in UTC and the display must follow another zone, shift it before passing it." />

    <.preview
      {assigns}
      code={~S|<.date value={DateTime.shift_zone!(@event.starts_at, "Europe/Lisbon")} />|}
      code_only
    />
    """
  end

  def render_section(%{section: :examples, id: :formatter} = assigns) do
    ~H"""
    <Markdown.prose content="The built-in formatter is English. Point `:date` at a module to use a CLDR library or your own translations; the module receives the date part as a `Date`, the style, and the locale." />

    <.preview {assigns} code={formatter_code()} code_lang={:elixir} code_only />
    """
  end

  def render_section(%{section: :examples, id: :outside} = assigns) do
    ~H"""
    <Markdown.prose content="Use `FlintUI.Format.date/2` when the formatted date is not the text of a component, such as an email subject, a page title, or a CSV cell. It uses the same formatter and returns the same string." />

    <.preview {assigns} code={outside_code()} code_lang={:elixir} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.date value={~D[2024-06-15]} format="long" />
    """
  end

  defp basic_code do
    """
    <.date value={@invoice.issued_on} />
    <.date value={@comment.inserted_at} />
    <.date value="2024-06-15" />
    """
    |> String.trim()
  end

  defp formatter_code do
    """
    # config/config.exs
    config :flint_ui, :date, {MyApp.Date, :format}

    defmodule MyApp.Date do
      def format(%{value: date, format: format, locale: locale}) do
        case Localize.Date.to_string(date, format: format, locale: locale || "en") do
          {:ok, string} -> string
          {:error, _reason} -> "—"
        end
      end
    end
    """
    |> String.trim()
  end

  defp outside_code do
    ~S"""
    title = "Invoice issued #{FlintUI.Format.date(invoice.issued_on, format: :long)}"
    csv = FlintUI.Format.date(invoice.issued_on, format: :short)
    """
    |> String.trim()
  end
end
