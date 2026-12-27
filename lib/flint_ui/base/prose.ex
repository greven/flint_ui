defmodule FlintUI.Base.Prose do
  @moduledoc """
  Provides a semantic wrapper for formatting bare HTML from Markdown or a CMS
  with shared typography and vertical rhythm.

  The headless component renders the chosen element and its content without
  adding behavior. The generated styled component adds `size` and `spacing`,
  both accepting `sm`, `md`, and `lg`, and formats headings, paragraphs, lists,
  links, blockquotes, `hr`, inline code, and `pre`/`code`.

      <.prose as="article" size="md" spacing="md">
        {raw(sanitized_html)}
      </.prose>

  Direct semantic HTML works too:

      <FlintUI.Base.prose as="article">
        <h2>Installation</h2>
        <p>Add FlintUI to your application.</p>
        <ul>
          <li>Add the dependency.</li>
          <li>Import the theme.</li>
        </ul>
      </FlintUI.Base.prose>

  Outer blocks use the spacing rhythm; nested lists and blockquotes use a
  tighter rhythm. The first and last children do not add outside margins.
  The default `md` spacing follows an ancestor's `--fl-flow` when a rhythm
  region such as `page_content` publishes its gap there, so prose inside the
  region keeps one scale; `sm` and `lg` pin the spacing scale instead.
  Heading offsets follow `--fl-shell-offset` when present, then the prose
  anchor-offset variable.

  Nested FlintUI components are excluded through their `data-element` hooks.
  Add `data-prose-ignore` to the root of a raw HTML subtree to exclude it too.
  Keep interactive demos and reference tables outside prose when possible.
  Use `table` for tabular data and compose code-panel actions with components
  such as `copy_button` and `collapsible`.

  Prose does not parse or sanitize HTML, generate heading IDs, or highlight
  syntax. Sanitize untrusted HTML before passing it through `raw`; ordinary
  HEEx slot content remains escaped.

  ## Accessibility

  The wrapper adds no role and no tab stop. Content keeps its native heading,
  list, link, and code semantics. Links remain underlined and keep a visible
  focus indicator. Choose `as="article"` for a self-contained composition and
  `as="section"` only when the region has an accessible name. Heading IDs and
  anchor links remain the caller's responsibility.

  ## Keyboard

  Prose adds no keyboard interaction. Links and other content keep their native
  keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "prose", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the prose region."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :prose,
      type: :typography,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{root: %{"data-element" => "prose", "data-part" => "root"}}
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc:
          "The HTML element for the prose region. Use `article` for a self-contained composition or `section` for a named region."
      },
      %{
        name: :rest,
        type: :global,
        doc:
          "Additional HTML attributes. Add `data-prose-ignore` to a raw subtree root to exclude it from prose formatting."
      }
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The semantic HTML content to format."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end
end
