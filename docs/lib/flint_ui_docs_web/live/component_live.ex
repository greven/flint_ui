defmodule FlintUIDocsWeb.ComponentLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.{ComponentExamples, Components, MarkdownRenderer}

  alias FlintUIDocsWeb.ComponentReference
  alias FlintUIDocsWeb.Enhancement.Components, as: ComponentEnhancements
  alias FlintUIDocsWeb.Enhancement.Controls

  @tab_defs [docs: "Docs", api: "API", css: "CSS"]
  @tabs %{"docs" => :docs, "api" => :api, "css" => :css}

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, component_id: nil, enhancement_state: %{})}
  end

  @impl true
  def handle_params(params, uri, socket) do
    %URI{path: path} = URI.parse(uri)
    document = Components.fetch_by_route!(path)
    tab = Map.get(@tabs, params["tab"], :docs)
    layer = if params["layer"] == "base", do: :base, else: :component

    enhancement_state =
      if socket.assigns.component_id == document.id do
        socket.assigns.enhancement_state
      else
        ComponentEnhancements.init(document)
      end

    {:noreply,
     assign(socket,
       document: document,
       component_id: document.id,
       enhancement_state: enhancement_state,
       prose: ComponentExamples.blocks(document),
       current_path: Components.route(document.id),
       page_title: document.title,
       tabs: tab_defs(document.id),
       tab: tab,
       layer: layer
     )}
  end

  @impl true
  def handle_event(
        "enhancement",
        %{"example_id" => example_id, "action" => action} = params,
        socket
      ) do
    document = socket.assigns.document

    case ComponentEnhancements.get(document.id, example_id) do
      nil ->
        {:noreply, socket}

      %{module: module, spec: spec} ->
        if function_exported?(module, :handle_event, 4) do
          entry = enhancement_entry(socket, document, module, spec, example_id)

          case module.handle_event(spec.key, action, params, entry.state) do
            {:ok, new_state} ->
              {:noreply, put_enhancement_entry(socket, example_id, %{entry | state: new_state})}

            :error ->
              {:noreply, socket}
          end
        else
          {:noreply, socket}
        end
    end
  end

  def handle_event("enhancement", _params, socket), do: {:noreply, socket}

  def handle_event("enhancement_control", %{"example_id" => example_id} = params, socket) do
    document = socket.assigns.document

    with %{module: module, spec: spec} <- ComponentEnhancements.get(document.id, example_id),
         entry <- enhancement_entry(socket, document, module, spec, example_id),
         {:ok, props} <- Controls.update_props(document, spec, entry.props, params) do
      {:noreply, put_enhancement_entry(socket, example_id, %{entry | props: props})}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("enhancement_control", _params, socket), do: {:noreply, socket}

  def handle_event("toggle_base", _params, socket) do
    %{document: document, layer: layer} = socket.assigns

    params =
      if layer == :base do
        [tab: "api"]
      else
        [tab: "api", layer: "base"]
      end

    {:noreply, push_patch(socket, to: Components.route(document.id, params))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <.page_header
        title={@document.title}
        description={@document.summary}
        style="--fl-page-header-spacing: var(--fl-spacing-sm);"
      >
        <:headline>Component</:headline>

        <:meta>
          <ComponentReference.status_badge status={@document.meta.status} />
          <.badge
            variant="subtle"
            color="neutral"
            size="sm"
            class="capitalize"
            icon={Components.type_icon(@document.meta.type)}
          >
            {to_string(@document.meta.type)}
          </.badge>

          <.badge
            variant="subtle"
            color="neutral"
            size="sm"
            icon="lucide-calendar-days"
          >
            Since {@document.meta.since}
          </.badge>
        </:meta>
      </.page_header>

      <.page_content data-component-document={@document.id}>
        <nav class="docs-tabs" aria-label="Component sections">
          <ul>
            <li :for={tab <- @tabs}>
              <.link
                patch={tab.href}
                class={["docs-tab", @tab == tab.id && "active"]}
                aria-current={if(@tab == tab.id, do: "page")}
                data-tab={tab.id}
              >
                {tab.label}
              </.link>
            </li>
          </ul>
        </nav>

        <section :if={@tab == :docs} id="docs-panel" data-tab-panel="docs">
          <ComponentReference.relations relations={@document.relations} />

          <.example_block
            :for={block <- @prose}
            block={block}
            document={@document}
            enhancement_state={@enhancement_state}
          />

          <ComponentReference.keyboard rows={@document.keyboard} />
        </section>

        <ComponentReference.api :if={@tab == :api} document={@document} layer={@layer} />
        <ComponentReference.css :if={@tab == :css} document={@document} />
      </.page_content>
    </Layouts.app>
    """
  end

  attr :block, :map, required: true
  attr :document, :map, required: true
  attr :enhancement_state, :map, required: true

  defp example_block(assigns) do
    {module, spec, entry, controls, code} =
      enhancement(assigns.document, assigns.block, assigns.enhancement_state)

    assigns =
      assign(assigns,
        module: module,
        spec: spec,
        entry: entry,
        controls: controls,
        code_html: code && MarkdownRenderer.render_code(code, "heex")
      )

    ~H"""
    <%= if @block.type == :example do %>
      <div id={"example-#{@block.id}"} class="docs-example" data-example-id={@block.id}>
        <%= if @module do %>
          <div class="docs-enhancement" data-enhancement={@block.id}>
            <span class="docs-enhancement-label">Interactive example</span>
            <Controls.form
              :if={@controls != []}
              example_id={@block.id}
              controls={@controls}
              props={@entry.props}
            />
            {@module.render(@spec.key, %{
              example_id: @block.id,
              props: @entry.props,
              state: @entry.state
            })}
          </div>
        <% end %>
        <%= if @code_html do %>
          <.prose class="docs-markdown docs-dynamic-code">{raw(@code_html)}</.prose>
        <% else %>
          <.prose class="docs-markdown">{raw(@block.html)}</.prose>
        <% end %>
      </div>
    <% else %>
      <.prose class="docs-markdown">{raw(@block.html)}</.prose>
    <% end %>
    """
  end

  defp enhancement(document, %{type: :example, id: example_id}, state) do
    case ComponentEnhancements.get(document.id, example_id) do
      nil ->
        {nil, nil, nil, [], nil}

      %{module: module, spec: spec} ->
        entry = enhancement_entry_from_state(document, module, spec, example_id, state)
        controls = ComponentEnhancements.controls(document, spec)
        code = ComponentEnhancements.code(module, spec, entry.props)
        {module, spec, entry, controls, code}
    end
  end

  defp enhancement(_document, _block, _state), do: {nil, nil, nil, [], nil}

  defp enhancement_entry(socket, document, module, spec, example_id) do
    enhancement_entry_from_state(
      document,
      module,
      spec,
      example_id,
      socket.assigns.enhancement_state
    )
  end

  defp enhancement_entry_from_state(document, module, spec, example_id, state) do
    Map.get(state, example_id) ||
      %{props: Controls.initial_props(document, spec), state: module.init(spec.key)}
  end

  defp put_enhancement_entry(socket, example_id, entry) do
    enhancement_state = Map.put(socket.assigns.enhancement_state, example_id, entry)
    assign(socket, :enhancement_state, enhancement_state)
  end

  defp tab_defs(component) do
    Enum.map(@tab_defs, fn {id, label} ->
      params = if id == :docs, do: [], else: [tab: Atom.to_string(id)]
      %{id: id, label: label, href: Components.route(component, params)}
    end)
  end
end
