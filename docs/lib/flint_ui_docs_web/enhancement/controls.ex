defmodule FlintUIDocsWeb.Enhancement.Controls do
  @moduledoc false

  use FlintUIDocsWeb, :html

  alias FlintUI.Styled.Color

  def resolve(document, spec) do
    Enum.map(spec.controls, fn key ->
      attr = fetch_attr!(document, key)

      attr
      |> Map.take([:name, :default, :values, :type, :doc, :allow_custom, :multi, :kind])
      |> Map.put(:key, key)
      |> Map.put(:label, control_label(key))
    end)
  end

  def initial_props(document, spec) do
    defaults =
      Map.new(spec.controls, fn key ->
        attr = fetch_attr!(document, key)
        {key, attr.default}
      end)

    Map.merge(defaults, spec.initial)
  end

  def update_props(document, spec, current, params) do
    Enum.reduce_while(spec.controls, {:ok, current}, fn key, {:ok, props} ->
      attr = fetch_attr!(document, key)

      case coerce_control(attr, params, Map.get(props, key)) do
        {:ok, value} -> {:cont, {:ok, Map.put(props, key, value)}}
        :error -> {:halt, :error}
      end
    end)
  end

  @doc false

  attr :example_id, :string, required: true
  attr :controls, :list, required: true
  attr :props, :map, required: true

  def form(assigns) do
    ~H"""
    <form
      id={"#{@example_id}-controls"}
      class="docs-controls"
      phx-change="enhancement_control"
      phx-submit="enhancement_control"
    >
      <input type="hidden" name="example_id" value={@example_id} />
      <div :for={control <- @controls} class="docs-control" data-control={control.key}>
        <label for={"#{@example_id}-control-#{control.key}"}>{control.label}</label>
        <%= case control.kind do %>
          <% :select -> %>
            <select
              id={"#{@example_id}-control-#{control.key}"}
              name={control.key}
              class="docs-control-input"
            >
              <option
                :for={value <- control.values}
                value={to_string(value)}
                selected={selected?(@props[control.key], value)}
              >
                {to_string(value)}
              </option>
            </select>
          <% :custom_select -> %>
            <div class="docs-control-composite">
              <select
                id={"#{@example_id}-control-#{control.key}"}
                name={"#{control.key}_preset"}
                class="docs-control-input"
              >
                <option
                  :for={value <- control.values}
                  value={to_string(value)}
                  selected={selected?(preset_value(control, @props), value)}
                >
                  {to_string(value)}
                </option>
                <option value="custom" selected={preset_value(control, @props) == "custom"}>
                  Custom
                </option>
              </select>
              <input
                id={"#{@example_id}-control-#{control.key}-custom"}
                type="text"
                name={"#{control.key}_custom"}
                value={custom_value(control, @props)}
                placeholder="Custom value"
                aria-label={"Custom #{control.label}"}
                class="docs-control-input"
              />
            </div>
          <% :boolean -> %>
            <span class="docs-control-checkbox">
              <input type="hidden" name={control.key} value="false" />
              <input
                id={"#{@example_id}-control-#{control.key}"}
                type="checkbox"
                name={control.key}
                value="true"
                checked={@props[control.key]}
              />
            </span>
          <% :number -> %>
            <input
              id={"#{@example_id}-control-#{control.key}"}
              type="number"
              step="any"
              name={control.key}
              value={format_value(@props[control.key])}
              class="docs-control-input"
            />
          <% :multi -> %>
            <input
              id={"#{@example_id}-control-#{control.key}"}
              type="text"
              name={control.key}
              value={format_multi(@props[control.key])}
              placeholder="Space-separated values"
              class="docs-control-input"
            />
          <% _ -> %>
            <input
              id={"#{@example_id}-control-#{control.key}"}
              type="text"
              name={control.key}
              value={format_value(@props[control.key])}
              class="docs-control-input"
            />
        <% end %>
      </div>
    </form>
    """
  end

  defp fetch_attr!(document, key) do
    attr =
      [document.styled_api.props, document.styled_api.content_attrs, document.base_api.attrs]
      |> Enum.find_value(fn attrs -> Enum.find(attrs, &(&1.name == key)) end)

    if is_nil(attr) do
      raise ArgumentError, "unknown enhancement control #{inspect(key)} for #{document.id}"
    end

    normalize(attr)
  end

  defp normalize(%{opts: opts} = attr) when is_list(opts) do
    %{
      name: attr.name,
      default: opts[:default],
      values: opts[:values] || [],
      type: attr.type,
      doc: attr[:doc],
      allow_custom: false,
      multi: false,
      boolean: attr.type == :boolean
    }
    |> put_kind()
  end

  defp normalize(attr) do
    attr
    |> Map.put_new(:default, nil)
    |> Map.put_new(:values, [])
    |> Map.put_new(:type, :string)
    |> Map.put_new(:doc, nil)
    |> Map.put_new(:allow_custom, false)
    |> Map.put_new(:multi, false)
    |> Map.put_new(:boolean, false)
    |> put_kind()
  end

  defp put_kind(attr) do
    kind =
      cond do
        attr.multi ->
          :multi

        attr.allow_custom and attr.values not in [nil, []] ->
          :custom_select

        attr.boolean or attr.type == :boolean or attr.values == [true, false] ->
          :boolean

        attr.values not in [nil, []] ->
          :select

        attr.type in [:integer, :number] ->
          :number

        true ->
          :text
      end

    Map.put(attr, :kind, kind)
  end

  defp coerce_control(attr, params, current) do
    key = Atom.to_string(attr.name)

    case attr.kind do
      :custom_select ->
        preset = Map.get(params, "#{key}_preset", preset_value(attr, %{attr.name => current}))

        if preset == "custom" do
          custom =
            params
            |> Map.get("#{key}_custom", "")
            |> to_string()
            |> String.trim()

          if valid_custom?(attr, custom), do: {:ok, custom}, else: :error
        else
          coerce_value(attr, preset)
        end

      :multi ->
        value = Map.get(params, key, format_multi(current))
        coerce_multi(attr, value)

      _ ->
        value = Map.get(params, key, current)
        coerce_value(attr, value)
    end
  end

  defp coerce_value(_attr, nil), do: {:ok, nil}

  defp coerce_value(attr, value) do
    cond do
      attr.kind == :boolean ->
        coerce_boolean(value)

      attr.kind == :number ->
        coerce_number(value)

      attr.kind in [:select, :custom_select] ->
        coerce_choice(attr, value)

      true ->
        {:ok, to_string(value)}
    end
  end

  defp coerce_choice(attr, value) do
    Enum.find_value(attr.values, :error, fn option ->
      if to_string(option) == to_string(value), do: {:ok, option}
    end)
  end

  defp coerce_boolean(value) when value in [true, "true", "on", "1"], do: {:ok, true}
  defp coerce_boolean(value) when value in [false, "false", "off", "0", ""], do: {:ok, false}
  defp coerce_boolean(_value), do: :error

  defp coerce_number(value) when is_number(value), do: {:ok, value}

  defp coerce_number(value) when is_binary(value) do
    case Integer.parse(value) do
      {integer, ""} ->
        {:ok, integer}

      _ ->
        case Float.parse(value) do
          {float, ""} -> {:ok, float}
          _ -> :error
        end
    end
  end

  defp coerce_number(_value), do: :error

  defp coerce_multi(attr, value) do
    case value |> to_string() |> String.trim() do
      "" ->
        {:ok, false}

      trimmed ->
        parts = String.split(trimmed, ~r/\s+/, trim: true)

        if Enum.all?(parts, fn part ->
             Enum.any?(attr.values, &(to_string(&1) == part))
           end) do
          {:ok, Enum.join(parts, " ")}
        else
          :error
        end
    end
  end

  defp valid_custom?(attr, value) do
    name = Atom.to_string(attr.name)

    if name == "color" or String.ends_with?(name, "_color") do
      Color.valid?(value)
    else
      value != ""
    end
  end

  defp preset_value(attr, props) do
    current = Map.get(props, attr.name)

    if Enum.any?(attr.values, &(to_string(&1) == to_string(current))) do
      to_string(current)
    else
      "custom"
    end
  end

  defp custom_value(attr, props) do
    if preset_value(attr, props) == "custom" do
      format_value(Map.get(props, attr.name))
    else
      ""
    end
  end

  defp selected?(current, option), do: to_string(current) == to_string(option)

  defp format_value(nil), do: ""
  defp format_value(value) when is_list(value), do: format_multi(value)
  defp format_value(value), do: to_string(value)

  defp format_multi(nil), do: ""
  defp format_multi(false), do: ""
  defp format_multi(value) when is_list(value), do: Enum.join(value, " ")
  defp format_multi(value), do: to_string(value)

  defp control_label(key) do
    key
    |> Atom.to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
  end
end
