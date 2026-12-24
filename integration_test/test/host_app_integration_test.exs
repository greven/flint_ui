defmodule FlintUI.HostAppIntegrationTest do
  use FlintUI.IntegrationCase, async: false

  setup_all do
    %{tmp: tmp, tarball: tarball} = prepare_npm_tarball()
    on_exit(fn -> File.rm_rf!(tmp) end)
    %{npm_tarball: tarball}
  end

  test "setup supports styled, headless, and themed host apps", %{npm_tarball: tarball} do
    with_host_app(tarball, fn app ->
      assert read_host_file!(app, "lib/host_app_web.ex") =~ "use FlintUI"
      refute read_host_file!(app, "lib/host_app_web.ex") =~ "import HostAppWeb.CoreComponents"

      refute read_host_file!(app, "lib/host_app_web/components/layouts.ex") =~
               "def flash_group"

      assert read_host_file!(app, "assets/css/app.css") =~ "@import \"flint_ui/flint.css\";"
      assert read_host_file!(app, "assets/js/app.js") =~ "from \"flint_ui\""
      assert read_host_file!(app, "assets/js/app.js") =~ "...flintHooks"
      assert read_host_file!(app, "config/config.exs") =~ "mode: :jit"
      assert read_host_file!(app, "mix.exs") =~ "flint.jit"

      write_host_file!(app, "test/integration_components_test.exs", component_tests())

      append_host_file!(
        app,
        "assets/css/app.css",
        "\n:root { --fl-color-primary: #123456; }\n"
      )

      mix!(app, ["format"])
      mix!(app, ["compile", "--warnings-as-errors"])
      mix!(app, ["test", "test/integration_components_test.exs", "--max-failures", "1"])
      mix!(app, ["assets.build"])

      css = bundle_host_css(app)
      assert css =~ "--fl-color-primary"
      assert css =~ "#123456"
      assert css =~ ~r/\[data-element=("button"|button)\]/
      assert File.exists?(Path.join(app, "priv/static/assets/js/app.js"))
      assert File.exists?(Path.join(app, "assets/node_modules/flint_ui/priv/static/flint.css"))
      assert File.exists?(Path.join(app, "assets/node_modules/flint_ui/priv/static/flint.js"))
    end)
  end

  test "ejected components compile and remain host-owned", %{npm_tarball: tarball} do
    with_host_app(tarball, fn app ->
      mix!(app, ["flint.add", "button", "--yes"])

      components = "lib/host_app_web/components.ex"
      assert read_host_file!(app, components) =~ "def button"

      append_host_file!(app, components, "\n# host-customization\n")
      mix!(app, ["flint.add", "button", "--yes"])
      assert read_host_file!(app, components) =~ "# host-customization"

      write_host_file!(app, "test/ejected_components_test.exs", ejected_component_tests())
      mix!(app, ["format"])
      mix!(app, ["compile", "--warnings-as-errors"])
      mix!(app, ["test", "test/ejected_components_test.exs", "--max-failures", "1"])
    end)
  end

  defp bundle_host_css(app) do
    assets = Path.join(app, "assets")
    esbuild = Path.join(assets, "node_modules/.bin/esbuild")

    run!(assets, esbuild, [
      "css/app.css",
      "--bundle",
      "--outfile=../integration.css"
    ])

    File.read!(Path.join(app, "integration.css"))
  end

  defp component_tests do
    ~S'''
    defmodule HostAppWeb.IntegrationComponentsTest do
      use ExUnit.Case, async: true

      import Phoenix.LiveViewTest, only: [render_component: 2]

      defmodule Styled do
        use Phoenix.Component
        use FlintUI

        def render(assigns) do
          ~H"""
          <.button id="styled-button" variant="solid" color="primary">Save</.button>
          <.input id="styled-email" name="email" type="email" label="Email" />
          """
        end
      end

      defmodule Headless do
        use Phoenix.Component
        use FlintUI.Base

        def render(assigns) do
          ~H"""
          <.button id="headless-button" phx-click="save">Save</.button>
          """
        end
      end

      test "styled components render through the host imports" do
        document = render_component(&Styled.render/1, %{}) |> LazyHTML.from_fragment()
        button = LazyHTML.query(document, "#styled-button")

        assert LazyHTML.attribute(button, "data-element") == ["button"]
        assert LazyHTML.attribute(button, "data-variant") == ["solid"]
        assert LazyHTML.attribute(button, "data-color") == ["primary"]

        assert document
               |> LazyHTML.query(~s([data-element="input"] input#styled-email))
               |> Enum.count() == 1
      end

      test "headless components use the separate base import" do
        document = render_component(&Headless.render/1, %{}) |> LazyHTML.from_fragment()
        button = LazyHTML.query(document, "#headless-button")

        assert LazyHTML.attribute(button, "data-element") == ["button"]
        assert LazyHTML.attribute(button, "data-variant") == []
        assert LazyHTML.attribute(button, "phx-click") == ["save"]
      end
    end
    '''
  end

  defp ejected_component_tests do
    ~S'''
    defmodule HostAppWeb.EjectedComponentsTest do
      use ExUnit.Case, async: true

      import Phoenix.LiveViewTest, only: [render_component: 2]

      defmodule Packaged do
        use Phoenix.Component
        use FlintUI

        def render(assigns) do
          ~H"""
          <.button id="packaged-button" variant="solid" color="primary">Save</.button>
          """
        end
      end

      defmodule Ejected do
        use Phoenix.Component
        use FlintUI, except: [:button]
        import HostAppWeb.Components

        def render(assigns) do
          ~H"""
          <.button id="ejected-button" variant="solid" color="primary">Save</.button>
          """
        end
      end

      test "packaged and ejected buttons expose the same semantic hooks" do
        for {module, id} <- [{Packaged, "packaged-button"}, {Ejected, "ejected-button"}] do
          document = render_component(&module.render/1, %{}) |> LazyHTML.from_fragment()
          button = LazyHTML.query(document, "##{id}")

          assert LazyHTML.attribute(button, "data-element") == ["button"]
          assert LazyHTML.attribute(button, "data-variant") == ["solid"]
          assert LazyHTML.attribute(button, "data-color") == ["primary"]
        end
      end
    end
    '''
  end
end
