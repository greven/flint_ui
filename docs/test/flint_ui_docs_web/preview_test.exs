defmodule FlintUIDocsWeb.PreviewTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias FlintUIDocsWeb.Preview

  defp render_preview(attrs) do
    attrs =
      Map.merge(
        %{preview_id: "test-preview", name: nil, code: ~s(<.button>Save</.button>)},
        attrs
      )

    render_component(fn assigns -> Preview.preview(assigns) end, attrs)
    |> LazyHTML.from_fragment()
  end

  defp count(document, selector) do
    document
    |> LazyHTML.query(selector)
    |> Enum.count()
  end

  test "a normal preview renders the demo canvas and its inner block" do
    document =
      render_preview(%{
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-canvas]") == 1
    assert count(document, "[data-preview-canvas] [data-demo]") == 1

    assert count(
             document,
             "[data-preview-canvas][phx-hook='FlintUIDocsWeb.Preview.PreviewResize']"
           ) ==
             1

    assert count(document, "[data-preview-code]") == 1
  end

  test "an actions slot renders in the canvas's top-right corner" do
    document =
      render_preview(%{
        actions: [
          %{
            inner_block: fn _changed, _assigns ->
              Phoenix.HTML.raw(~s(<button data-demo-action>Replay</button>))
            end
          }
        ],
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-canvas] [data-preview-actions] [data-demo-action]") == 1
  end

  test "text and number controls are sized to the values they edit" do
    document =
      render_preview(%{
        controls: [
          %{key: :offset, type: :number, default: 4, label: "Offset"},
          %{key: :label, type: :string, default: "68", label: "Label"},
          %{
            key: :variant,
            type: :select,
            default: "solid",
            label: "Variant",
            values: ["solid", "outline"]
          }
        ],
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-controls] input[name='offset'].w-16") == 1

    assert count(
             document,
             "[data-preview-controls] input[name='offset'].keeper-ignore"
           ) == 1

    assert count(document, "[data-preview-controls] input[name='label'].w-24") == 1
    assert count(document, "[data-preview-controls] select[name='variant']") == 1
  end

  test "code-only renders the code panel without a canvas or controls" do
    document =
      render_preview(%{
        code_only: true,
        controls: [%{key: :color, type: :select, default: "neutral", label: "Color"}]
      })

    assert count(document, "[data-preview]") == 1
    assert count(document, "[data-preview-canvas]") == 0
    assert count(document, "[data-preview-controls]") == 0
    assert count(document, "[data-preview-code].rounded-lg.border") == 1
    assert count(document, "[data-code-header]") == 1
    assert count(document, "code#test-preview-code") == 1
    assert count(document, "button[aria-label='Copy code']") == 1
    assert count(document, "[phx-hook='FlintUIDocsWeb.Preview.PreviewResize']") == 0
    assert count(document, "[data-preview-resize-rail]") == 0
  end

  test "code-only keeps code flavors and the source toggle" do
    document =
      render_preview(%{
        code_only: true,
        codes: [
          heex: ~s(<.button>Save</.button>),
          css: ~s([data-element="button"] { color: red; })
        ],
        source: %{
          code: "def render_section(_assigns), do: nil",
          callback: "render_section/1",
          path: "lib/flint_ui_docs_web/docs/button.ex",
          line: 12
        }
      })

    assert count(document, "[data-preview-code] [role='tablist']") == 1
    assert count(document, "[role='tab']") == 2
    assert count(document, "#test-preview-source-toggle") == 1
  end

  test "code_lang labels a single code string" do
    document =
      render_preview(%{
        code_only: true,
        code_lang: :css,
        code: ~s([data-element="header"] { display: none; })
      })

    assert count(document, "[data-code-header] [title='CSS']") == 1
  end

  test "code_lang defaults flavors that do not set a lang" do
    document =
      render_preview(%{
        code_only: true,
        code_lang: :css,
        codes: [
          ~s([data-element="header"] { display: none; }),
          heex: "<.header />"
        ]
      })

    assert document
           |> LazyHTML.query("[role='tab']")
           |> Enum.map(&(LazyHTML.text(&1) |> String.trim())) == ["CSS", "HEEx"]
  end

  test "resizable adds a vertical rail outside the canvas's right edge" do
    document =
      render_preview(%{
        resizable: true,
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(
             document,
             "[data-preview-frame] > [data-preview-resize-shell] > [data-preview-canvas]"
           ) == 1

    assert count(
             document,
             "[data-preview-resize-shell] > [data-preview-resize-rail][role='separator']" <>
               "[aria-orientation='vertical'][aria-controls='test-preview-canvas']" <>
               "[aria-label='Resize preview width'][aria-valuemin='240'][tabindex='0']"
           ) == 1

    assert count(document, "[data-preview-resize-handle]") == 0
    assert count(document, "[data-preview-resize-reset]") == 0
    assert count(document, "[data-preview-size][hidden]") == 1
  end

  test "resizable is off by default" do
    document =
      render_preview(%{
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-resize-rail]") == 0
    assert count(document, "[data-preview-size]") == 0
  end

  test "code-only ignores resizable" do
    document = render_preview(%{code_only: true, resizable: true})

    assert count(document, "[data-preview-resize-shell]") == 0
    assert count(document, "[data-preview-resize-rail]") == 0
    assert count(document, "[data-preview-size]") == 0
  end

  test "fullscreen adds a stage and enter/exit controls around the canvas and controls" do
    document =
      render_preview(%{
        fullscreen: true,
        controls: [
          %{
            key: :color,
            type: :select,
            default: "neutral",
            label: "Color",
            values: ["neutral", "primary"]
          }
        ],
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(
             document,
             "[data-preview-stage] [data-preview-fullscreen-controls][phx-hook='FlintUIDocsWeb.Preview.PreviewFullscreen']"
           ) == 1

    assert count(document, "[data-preview-stage] [data-preview-canvas] [data-demo]") == 1
    assert count(document, "[data-preview-stage] [data-preview-controls]") == 1

    assert count(document, "[data-preview-fullscreen-enter][aria-label='Enter fullscreen']") ==
             1

    assert count(
             document,
             "[data-preview-fullscreen-exit][aria-label='Exit fullscreen'][hidden]"
           ) == 1
  end

  test "fullscreen is off by default" do
    document =
      render_preview(%{
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-fullscreen-controls]") == 0
    assert count(document, "[data-preview-fullscreen-enter]") == 0
  end

  test "fullscreen is ignored by code-only previews" do
    document = render_preview(%{code_only: true, fullscreen: true})

    assert count(document, "[data-preview-stage]") == 0
    assert count(document, "[data-preview-fullscreen-enter]") == 0
  end

  test "chrome frames the canvas with a window title bar" do
    document =
      render_preview(%{
        chrome: true,
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-chrome]") == 1
    assert count(document, "[data-preview-chrome] [data-preview-chrome-dot]") == 3

    assert count(
             document,
             "[data-preview-resize-shell] > [data-preview-chrome] + [data-preview-canvas]"
           ) == 1

    assert count(document, "[data-preview-chrome] [data-demo]") == 0
  end

  test "chrome is off by default" do
    document =
      render_preview(%{
        inner_block: [
          %{
            inner_block: fn _changed, _props ->
              Phoenix.HTML.raw(~s(<span data-demo>Demo</span>))
            end
          }
        ]
      })

    assert count(document, "[data-preview-chrome]") == 0
  end

  test "code-only ignores chrome" do
    document = render_preview(%{code_only: true, chrome: true})

    assert count(document, "[data-preview-chrome]") == 0
    assert count(document, "[data-preview-canvas]") == 0
  end

  test "code-only requires code" do
    assert_raise ArgumentError, ~r/code-only preview needs/, fn ->
      render_preview(%{code_only: true, code: nil})
    end
  end

  test "code-only cannot be combined with preview_only" do
    assert_raise ArgumentError, ~r/cannot also set :preview_only/, fn ->
      render_preview(%{code_only: true, preview_only: true})
    end
  end

  test "a preview with a canvas requires an inner block" do
    assert_raise ArgumentError, ~r/inner_block/, fn ->
      render_preview(%{})
    end
  end
end
