defmodule FlintUI.Styled do
  @moduledoc """
  The styled (themed) FlintUI components, compiled into this module.

  Each styled component wraps a headless base component (see `FlintUI.Base`)
  with the presentational props the theme targets: `variant`, `color`, `size`,
  and so on, mapped onto the `data-*` hooks the theme stylesheet styles. The
  components are compiled from the registry (`FlintUI.Registry`) and the
  templates in `priv/templates/styled`, so the styled API has a single source
  of truth.

  Import them with `use FlintUI` — see `FlintUI.__using__/1` for usage, the
  `only:`/`except:` options, and the Phoenix component setup requirement.

  ## Theming

  Styling lives in the theme stylesheet, imported from the library:

      @import "flint_ui/flint.css";

  Put token overrides (`--fl-*` custom properties) and your own rules targeting
  the components' `data-*` hooks in your app stylesheet after the import.
  """

  use Phoenix.Component

  @components FlintUI.Registry.entries() |> Enum.map(& &1.name)

  # Define the styled components through the same code path the registry and
  # templates describe, mirroring how `FlintUI.Base` defines the base components.
  # `@external_resource` makes Mix recompile this module when a template
  # changes; files read at compile time are not tracked otherwise.
  for name <- @components do
    @external_resource Path.join([
                         :code.priv_dir(:flint_ui),
                         "templates",
                         "styled",
                         "#{name}.ex.eex"
                       ])

    Code.eval_quoted(
      quote do
        require FlintUI.Styled.API
        FlintUI.Styled.API.component(unquote(name))
      end,
      [],
      __ENV__
    )
  end
end
