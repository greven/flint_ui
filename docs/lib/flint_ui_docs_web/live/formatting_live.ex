defmodule FlintUIDocsWeb.FormattingLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocsWeb.DocsComponents

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Formatting")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} section={:guides} page={:formatting}>
      <div class="max-w-3xl">
        <DocsComponents.docs_page_header
          title="Formatting"
          subtitle="Numbers, dates, and relative times format on the server. The helpers render that text, and the same formatters are available when the string never reaches a template."
        />

        <DocsComponents.section title="Formatting outside a component" id="outside">
          <DocsComponents.content_paragraph class="mt-3">
            Use <code class="docs-code font-mono">FlintUI.Format</code>
            for an email subject, a flash message, a page title, a CSV cell, a JSON payload, an <code class="docs-code font-mono">aria-label</code>, or a test assertion. Each function
            returns exactly the string the matching component would render.
          </DocsComponents.content_paragraph>

          <DocsComponents.code_block code={snippet(:outside)} lang={:elixir} />
        </DocsComponents.section>

        <DocsComponents.section title="One configuration" id="configuration">
          <DocsComponents.content_paragraph class="mt-3">
            The functions read the same configuration keys as the components. A configured adapter
            receives the same options from both paths, so it is defined once.
          </DocsComponents.content_paragraph>

          <DocsComponents.code_block code={snippet(:configuration)} lang={:elixir} />

          <DocsComponents.content_paragraph class="mt-3">
            The built-in formatters are English and dependency-free. For another locale, or to
            match CLDR exactly, configure a formatter. See <a
              href="/components/number"
              class="docs-link"
            >Number</a>, <a href="/components/date" class="docs-link">Date</a>, and
            <a href="/components/relative_time" class="docs-link">Relative Time</a>
            for the adapter examples.
          </DocsComponents.content_paragraph>
        </DocsComponents.section>

        <DocsComponents.section title="Component or function?" id="when">
          <DocsComponents.content_paragraph class="mt-3">
            Use the component when the formatted value is the text on screen. The component owns
            the semantic element, the locale attribute, and the number animation. Use
            <code class="docs-code font-mono">FlintUI.Format</code>
            when the value is consumed by something else.
          </DocsComponents.content_paragraph>

          <DocsComponents.content_paragraph class="mt-3">
            Do not pass a preformatted string back to a component that formats its own value. Pass
            the raw number, date, or timestamp to the component and let it format once.
          </DocsComponents.content_paragraph>
        </DocsComponents.section>

        <DocsComponents.section title="Errors" id="errors">
          <DocsComponents.content_paragraph class="mt-3">
            Invalid values, options, and formatter configurations raise <code class="docs-code font-mono">ArgumentError</code>. A configured formatter may
            return a string or an ok tuple; it decides
            how to handle a formatting error, such as returning a fallback string.
          </DocsComponents.content_paragraph>
        </DocsComponents.section>
      </div>
    </Layouts.app>
    """
  end

  defp snippet(:outside) do
    """
    FlintUI.Format.number(1234.5, format: :currency, currency: "EUR", locale: "de-DE")
    FlintUI.Format.date(~D[2024-06-15], format: :long)
    FlintUI.Format.relative_time(at, now: now, format: :short)
    """
    |> String.trim()
  end

  defp snippet(:configuration) do
    """
    config :flint_ui, :number, {MyApp.Number, :format}
    config :flint_ui, :date, {MyApp.Date, :format}
    config :flint_ui, :relative_time, {MyApp.RelativeTime, :format}
    """
    |> String.trim()
  end
end
