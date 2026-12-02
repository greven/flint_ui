defmodule FlintUIDocsWeb.Docs.CloseButton do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :close_button

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet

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
        controls: [%{key: :size, type: :select, default: "xs", label: "Size"}]
      },
      %{tab: :styled, section: :usage, id: :label, title: "Accessible Name"},
      %{
        tab: :styled,
        section: :examples,
        id: :dismiss,
        title: "Dismiss a Surface",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|Use the close button for a surface that dismisses itself: a dialog, a drawer, an alert, a badge, or a custom panel. The component owns the native button, `type="button"`, and the `aria-label`; pass the action through `phx-click` or another event hook.|
    } />
    <.preview :let={props} {assigns} code={&basic_code/1}>
      <div class="fl-stack fl-gap-md fl-max-w-md">
        <div class="fl-cluster fl-items-start fl-justify-between fl-gap-md fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
          <div class="fl-stack fl-gap-xs">
            <p class="fl-text-sm fl-font-medium fl-text-highlighted">Deploy preview</p>
            <p class="fl-text-sm fl-text-toned">
              The build finished. Promote it when you are ready.
            </p>
          </div>
          <Components.close_button label="Dismiss deploy preview" size={props.size} />
        </div>
        <div class="fl-cluster fl-items-center fl-justify-between fl-gap-md fl-rounded-md fl-bg-subtle fl-p-sm">
          <p class="fl-text-sm fl-text-toned">Dismissible detail</p>
          <Components.close_button label="Dismiss detail" size={props.size} />
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :label} = assigns) do
    ~H"""
    <.prose content={
      ~s|The visible content is usually only an icon, so `label` carries the accessible name. Make it specific when several close controls share a page: "Close settings" and "Dismiss notice" are clearer than two buttons named "Close".|
    } />
    <.preview {assigns} code={label_code()}>
      <div class="fl-cluster fl-gap-sm">
        <Components.close_button label="Close settings" size="sm" />
        <Components.close_button label="Dismiss notice" size="sm" />
        <Components.close_button label="Close invite dialog" size="sm" />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :dismiss} = assigns) do
    ~H"""
    <.prose content="The action belongs to the surface. A dialog or drawer dispatches its own close command; an alert can push a server event and hide itself. The close button stays a presentation and accessibility primitive, so it never guesses what it should close." />
    <.preview {assigns} code={dismiss_code()} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-cluster fl-items-center fl-gap-sm">
      <Components.close_button label="Close small" size="sm" />
      <Components.close_button label="Close default" />
      <Components.close_button label="Close large" size="lg" />
    </div>
    """
  end

  defp basic_code(props) do
    Snippet.component(".close_button", [
      Snippet.attr("label", "Dismiss deploy preview"),
      Snippet.attr("size", props.size, "xs")
    ])
  end

  defp label_code do
    [
      Snippet.component(".close_button", [Snippet.attr("label", "Close settings")]),
      Snippet.component(".close_button", [Snippet.attr("label", "Dismiss notice")])
    ]
    |> Enum.join("\n")
  end

  defp dismiss_code do
    """
    <div id="build-notice" class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
      <p>Build ready to promote.</p>
      <.close_button
        label="Dismiss notice"
        phx-click={JS.toggle(to: "#build-notice")}
      />
    </div>
    """
    |> String.trim()
  end
end
