defmodule FlintUI.PartsContract do
  @moduledoc false

  # Checks a component's @flint_schema metadata against the DOM it renders:
  # every attribute emitted on a part element must be declared for that part,
  # and every declared state selector must match the DOM in the scenarios that
  # exercise it (and not match in the ones that do not). This guards the
  # hand-written build_attrs/1 against the generated parts_attrs/0 and states/0.

  import ExUnit.Assertions

  alias FlintUI.TestDOM

  # Static SVG and presentational attributes are markup, not state: they never
  # vary with assigns, so the contract ignores them instead of requiring every
  # schema to declare them. Everything component-driven (data-*, ARIA, ids,
  # hooks) stays checked.
  @static_attrs MapSet.new(~w(viewBox width height fill focusable xmlns stroke stroke-width
    stroke-linecap stroke-linejoin stroke-dasharray stroke-dashoffset fill-rule
    clip-rule d x y x1 y1 x2 y2 cx cy r rx ry points transform opacity
    stop-color offset preserveAspectRatio))

  @doc "Returns the declared attribute names per part, as plain attribute names."
  def declared(module) do
    Map.new(module.parts_attrs(), fn {part, attrs} ->
      {part, MapSet.new(attrs, &attr_key(&1.name))}
    end)
  end

  @doc """
  Asserts every attribute rendered on the component's part elements is declared
  for that part. Pass `ignore:` for caller attributes (`:rest`) that are not
  part of the component's own metadata.
  """
  def assert_emitted_declared(module, document, opts \\ []) do
    ignore = MapSet.new(opts[:ignore] || [])
    declared = declared(module)
    part_values = part_values(module)
    element = root_element(module)
    root_selector = ~s([data-element="#{element}"])

    assert TestDOM.count(document, root_selector) >= 1,
           "#{inspect(module)} did not render its root element #{inspect(root_selector)}"

    for {part, names} <- declared do
      selector =
        case part do
          :root -> root_selector
          part -> ~s(#{root_selector} [data-part="#{part_values[part] || part}"])
        end

      for attrs <- document |> TestDOM.query(selector) |> LazyHTML.attributes() do
        emitted = MapSet.new(attrs, &elem(&1, 0))

        undeclared =
          emitted
          |> MapSet.difference(ignore)
          |> MapSet.difference(names)
          |> MapSet.difference(@static_attrs)

        assert MapSet.size(undeclared) == 0,
               "part #{inspect(part)} of #{inspect(module)} renders undeclared attributes: #{inspect(MapSet.to_list(undeclared))}"
      end
    end
  end

  @doc """
  Asserts the declared state selector matches the document (the default) or
  does not match it (`present?: false`).
  """
  def assert_state(module, document, name, present? \\ true) do
    state = Enum.find(module.states(), &(&1.name == name))

    unless state do
      flunk("#{inspect(module)} does not declare a state named #{inspect(name)}")
    end

    count = TestDOM.count(document, state.selector)

    if present? do
      assert count == 1,
             "expected state #{inspect(name)} selector #{inspect(state.selector)} to match once, matched #{count}"
    else
      assert count == 0,
             "expected state #{inspect(name)} selector #{inspect(state.selector)} to not match"
    end
  end

  # The declared `data-part` value per part: parts are queried by the value the
  # schema declares, not by the part key, so hyphenated hooks ("head-row" for
  # the :head_row key) are checked too.
  defp part_values(module) do
    Map.new(module.parts_attrs(), fn {part, attrs} ->
      value =
        Enum.find_value(attrs, fn
          %{name: "[data-part]", value: value} when is_binary(value) -> value
          _ -> nil
        end)

      {part, value}
    end)
  end

  defp root_element(module) do
    root = Keyword.get(module.parts_attrs(), :root) || []

    case Enum.find(root, &(&1.name == "[data-element]")) do
      %{value: value} when is_binary(value) ->
        value

      _ ->
        flunk("#{inspect(module)} does not declare [data-element] on its root part")
    end
  end

  defp attr_key(name), do: name |> String.trim_leading("[") |> String.trim_trailing("]")
end
