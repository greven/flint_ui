defmodule FlintUI.Meta do
  @moduledoc """
  FlintUI component metadata.

  `name` is the component's atom identifier (e.g. `:button`), matching the names
  returned by `FlintUI.Base.components/0` and accepted by `FlintUI.API.component_module/1`.
  The nested `Event`, `PartAttr`, `CSSVar`, `Keyboard`, `State`, and `Command`
  structs use strings, since they name HTML attributes, events, CSS properties,
  state hooks, and commands.
  """

  defmodule Event do
    @moduledoc """
    FlintUI component event metadata.
    """

    @type source :: :client | :server

    @type t :: %__MODULE__{
            name: String.t(),
            source: source(),
            required: boolean(),
            doc: String.t()
          }

    @enforce_keys [:name, :source, :doc]
    defstruct [:name, :source, :doc, required: false]
  end

  defmodule PartAttr do
    @moduledoc """
    Describes a single HTML/data attribute that is applied to a component part's
    root element via `build_attrs/1` or managed by the component's JavaScript hook.
    """

    @type t :: %__MODULE__{
            name: String.t(),
            value: String.t() | nil,
            description: String.t() | nil
          }

    @enforce_keys [:name]
    defstruct [:name, :value, :description]
  end

  defmodule CSSVar do
    @moduledoc """
    Describes a CSS custom property emitted by a component, typically set by the
    component's JavaScript hook for use in animations or layout calculations.
    """

    @type t :: %__MODULE__{name: String.t(), description: String.t() | nil}

    @enforce_keys [:name]
    defstruct [:name, :description]
  end

  defmodule Keyboard do
    @moduledoc """
    Describes a keyboard interaction supported by a component.
    """

    @type t :: %__MODULE__{keys: String.t(), description: String.t()}

    @enforce_keys [:keys, :description]
    defstruct [:keys, :description]
  end

  defmodule State do
    @moduledoc """
    Describes a state selector a component exposes.

    FlintUI renders ordinary HTML, so a state is a `data-*` hook rather than the
    `:state()` pseudo-class a custom element would expose. `selector` is the full
    selector that matches the component or one of its parts in that state.
    """

    @type t :: %__MODULE__{
            name: String.t(),
            description: String.t(),
            selector: String.t()
          }

    @enforce_keys [:name, :description, :selector]
    defstruct [:name, :description, :selector]
  end

  defmodule Command do
    @moduledoc """
    Describes a client command a component accepts through `FlintUI.command/5`
    or its typed helper.
    """

    @type t :: %__MODULE__{
            name: String.t(),
            doc: String.t(),
            payload: String.t() | nil,
            result: String.t() | nil
          }

    @enforce_keys [:name, :doc]
    defstruct [:name, :doc, :payload, :result]
  end

  # Meta

  # Canonical ordering for the component types.
  @types [
    :layout,
    :element,
    :typography,
    :action,
    :form,
    :data,
    :feedback,
    :navigation,
    :overlay,
    :helper
  ]

  @type type ::
          :element
          | :typography
          | :layout
          | :action
          | :form
          | :data
          | :feedback
          | :navigation
          | :overlay
          | :helper

  @doc """
  Returns the component types in their canonical display order.
  """
  def types, do: @types

  @type t :: %__MODULE__{
          name: atom(),
          type: type(),
          since: String.t(),
          status: :stable | :draft | :deprecated
        }

  @enforce_keys [:name, :type, :since, :status]
  defstruct [:name, :type, :since, :status]
end
