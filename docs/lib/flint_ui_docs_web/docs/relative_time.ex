defmodule FlintUIDocsWeb.Docs.RelativeTime do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :relative_time

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Markdown

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{tab: :styled, section: :usage, id: :basic, title: "Usage"},
      %{tab: :styled, section: :usage, id: :format, title: "Format"},
      %{tab: :styled, section: :usage, id: :numeric, title: "Named Forms"},
      %{tab: :styled, section: :usage, id: :server, title: "Server-rendered"},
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
        title: "Outside a Component",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="A relative time turns a timestamp into readable copy such as `3 hours ago` or `in 2 days`. The component renders a native `<time>` element with the canonical timestamp in `datetime`, so the markup stays machine-readable and the phrase is computed on the server." />

    <.prose content="`at` accepts a `DateTime`, `NaiveDateTime`, `Date`, or ISO 8601 string. `now` sets the instant the phrase is relative to; it defaults to `DateTime.utc_now()`, and passing it keeps a render deterministic." />

    <.preview {assigns} code={basic_code()}>
      <div class="fl-stack fl-gap-sm">
        <Components.relative_time at={~U[2024-06-15 09:00:00Z]} now={now()} />
        <Components.relative_time at={~U[2024-06-15 14:00:00Z]} now={now()} />
        <Components.relative_time at={~D[2024-06-14]} now={now()} />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :format} = assigns) do
    ~H"""
    <.prose content="`format` selects the phrase style: `long` writes the unit out, `short` abbreviates it, and `narrow` drops the space. The built-in formatter is English; a configured formatter receives the same value." />

    <.preview
      {assigns}
      code={~S|<.relative_time at={@comment.inserted_at} format="long" />
    <.relative_time at={@comment.inserted_at} format="short" />
    <.relative_time at={@comment.inserted_at} format="narrow" />|}
    >
      <div class="fl-stack fl-gap-sm">
        <Components.relative_time at={~U[2024-06-15 09:00:00Z]} now={now()} format="long" />
        <Components.relative_time at={~U[2024-06-15 09:00:00Z]} now={now()} format="short" />
        <Components.relative_time at={~U[2024-06-15 09:00:00Z]} now={now()} format="narrow" />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :numeric} = assigns) do
    ~H"""
    <.prose content="With `numeric=&quot;auto&quot;` (the default), a whole day, week, month, or year uses the named form where one exists. `numeric=&quot;always&quot;` always renders a number." />

    <.preview
      {assigns}
      code={~S|<.relative_time at={@comment.inserted_at} numeric="auto" />
    <.relative_time at={@comment.inserted_at} numeric="always" />|}
    >
      <div class="fl-grid fl-grid-cols-2 fl-gap-md">
        <div class="fl-stack fl-gap-xs">
          <span class="fl-text-xs fl-text-muted">auto</span>
          <Components.relative_time at={~U[2024-06-14 12:00:00Z]} now={now()} numeric="auto" />
          <Components.relative_time at={~U[2024-06-08 12:00:00Z]} now={now()} numeric="auto" />
        </div>
        <div class="fl-stack fl-gap-xs">
          <span class="fl-text-xs fl-text-muted">always</span>
          <Components.relative_time at={~U[2024-06-14 12:00:00Z]} now={now()} numeric="always" />
          <Components.relative_time at={~U[2024-06-08 12:00:00Z]} now={now()} numeric="always" />
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :server} = assigns) do
    ~H"""
    <.prose content="The phrase is rendered once, on the server. The component does not start a timer, so a page that stays open keeps the phrase it was rendered with. Re-render it as part of the host's normal cycle, or pass a new `now` when the surrounding view already updates." />

    <.prose content="For a timestamp that must be exact in tests or reports, pass `now` explicitly rather than relying on the wall clock." />

    <.preview
      {assigns}
      code={~S|<.relative_time at={@invoice.issued_at} now={~U[2024-06-15 12:00:00Z]} />|}
      code_only
    />
    """
  end

  def render_section(%{section: :examples, id: :formatter} = assigns) do
    ~H"""
    <.prose content="The built-in formatter is English. Point `:relative_time` at a module to use a CLDR library or your own translations; the module receives the `at` and `now`, the style, the numeric mode, and the locale." />

    <.preview {assigns} code={formatter_code()} code_lang={:elixir} code_only />
    """
  end

  def render_section(%{section: :examples, id: :outside} = assigns) do
    ~H"""
    <Markdown.prose content="Use `FlintUI.Format.relative_time/2` when the phrase is not the text of a component, such as an email subject or a page title. Pass `now` when the output must be deterministic; otherwise it defaults to `DateTime.utc_now()`." />

    <.preview {assigns} code={outside_code()} code_lang={:elixir} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.relative_time at={~U[2024-06-15 09:00:00Z]} now={now()} />
    """
  end

  defp now, do: ~U[2024-06-15 12:00:00Z]

  defp basic_code do
    """
    <.relative_time at={@comment.inserted_at} />
    <.relative_time at={@comment.inserted_at} now={~U[2024-06-15 12:00:00Z]} />
    <.relative_time at={~D[2024-06-14]} />
    """
    |> String.trim()
  end

  defp formatter_code do
    """
    # config/config.exs
    config :flint_ui, :relative_time, {MyApp.RelativeTime, :format}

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
    """
    |> String.trim()
  end

  defp outside_code do
    """
    subject = "Updated " <> FlintUI.Format.relative_time(post.updated_at, format: :short)
    title = FlintUI.Format.relative_time(post.updated_at, now: now, numeric: :always)
    """
    |> String.trim()
  end
end
