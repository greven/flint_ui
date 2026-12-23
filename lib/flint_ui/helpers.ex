defmodule FlintUI.Helpers do
  @moduledoc """
  Helpers that replace the ones `phx.new` generates in `MyAppWeb.CoreComponents`.

  Import this module where your HTML helpers live, then a `CoreComponents`
  module that only held these helpers can be deleted:

      import FlintUI.Helpers

  `show/2` and `hide/2` toggle an element from a `Phoenix.LiveView.JS` command
  with a fade, lift, and scale transition. The classes follow the CSS layer you
  installed:

    * `config :flint_ui, :helpers, css: :tailwind` uses the same Tailwind classes
      as the generated `CoreComponents` helpers. `mix flint.setup --tailwind`
      writes this and adds the classes to the Tailwind source scan.
    * `css: :flint` (the default) uses `fl-*` utilities. The JIT safelists them,
      and the static utility sheet includes them.
    * `css: :none` toggles visibility without a transition.

  `translate_error/1` and `translate_errors/1,2` turn changeset errors into
  strings. Raw `{message, options}` tuples interpolate `%{key}` placeholders by
  default. Configure a Gettext backend to reuse your existing translations:

      config :flint_ui, :gettext_backend, MyAppWeb.Gettext

  Errors use the `"errors"` domain; override it with `:gettext_domain`. A custom
  translator still wins over Gettext:

      config :flint_ui, :translate_error, {MyModule, :translate_error}

  The custom function receives the raw `{message, options}` tuple. It may also be
  given as `{module, function, extra_args}` (the tuple is passed first) or as a
  one-arity function.
  """

  alias Phoenix.LiveView.JS

  # Keep these class strings literal: the Tailwind installer safelists them and
  # the JIT compiler reads them as-is.
  @tailwind_show {"transition-all ease-out duration-300",
                  "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95",
                  "opacity-100 translate-y-0 sm:scale-100"}
  @tailwind_hide {"transition-all ease-in duration-200", "opacity-100 translate-y-0 sm:scale-100",
                  "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"}
  @flint_show {"fl-transition-all fl-ease-out fl-duration-slow",
               "fl-opacity-0 fl-translate-y-lg sm:fl-translate-y-0 sm:fl-scale-95",
               "fl-opacity-100 fl-translate-y-0 sm:fl-scale-100"}
  @flint_hide {"fl-transition-all fl-ease-in fl-duration-base",
               "fl-opacity-100 fl-translate-y-0 sm:fl-scale-100",
               "fl-opacity-0 fl-translate-y-lg sm:fl-translate-y-0 sm:fl-scale-95"}

  @flint_classes [@flint_show, @flint_hide]
                 |> Enum.flat_map(&Tuple.to_list/1)
                 |> Enum.flat_map(&String.split/1)
                 |> Enum.uniq()

  @doc """
  Shows the element matching `selector` from a `Phoenix.LiveView.JS` command.

  Drop-in replacement for the generated `CoreComponents.show/2`.

      <FlintUI.Base.button phx-click={FlintUI.Helpers.show("#invite")}>Invite</FlintUI.Base.button>
  """
  def show(js \\ %JS{}, selector), do: transition(js, selector, :show)

  @doc """
  Hides the element matching `selector` from a `Phoenix.LiveView.JS` command.

  Drop-in replacement for the generated `CoreComponents.hide/2`.
  """
  def hide(js \\ %JS{}, selector), do: transition(js, selector, :hide)

  @doc false
  def safelist do
    if css() == :flint, do: @flint_classes, else: []
  end

  @doc false
  def tailwind_safelist do
    [@tailwind_show, @tailwind_hide]
    |> Enum.flat_map(&Tuple.to_list/1)
    |> Enum.flat_map(&String.split/1)
    |> Enum.uniq()
  end

  @doc """
  Translates one error message.

  Binary messages pass through unchanged. A raw `{message, options}` tuple is
  translated by the configured translator, a configured Gettext backend, or
  `%{key}` interpolation, in that order.
  """
  def translate_error(message) when is_binary(message), do: message

  def translate_error({message, opts}) when is_binary(message) and is_list(opts) do
    case Application.get_env(:flint_ui, :translate_error) do
      {module, function} when is_atom(module) and is_atom(function) ->
        apply(module, function, [{message, opts}])

      {module, function, args} when is_atom(module) and is_atom(function) and is_list(args) ->
        apply(module, function, [{message, opts} | args])

      function when is_function(function, 1) ->
        function.({message, opts})

      _ ->
        translate_with_gettext(message, opts)
    end
  end

  def translate_error(other), do: to_string(other)

  @doc """
  Translates a list of errors into strings.

  Without a field, every error is translated. With a field, only errors keyed by
  that field are translated, matching `CoreComponents.translate_errors/2`.
  """
  def translate_errors(errors, field \\ nil)
  def translate_errors(errors, _field) when not is_list(errors), do: []
  def translate_errors(errors, nil), do: Enum.map(errors, &translate_error/1)

  def translate_errors(errors, field) do
    for {^field, message} <- errors, do: translate_error(message)
  end

  defp transition(js, selector, kind) do
    case {css(), kind} do
      {:tailwind, :show} -> JS.show(js, to: selector, time: 300, transition: @tailwind_show)
      {:tailwind, :hide} -> JS.hide(js, to: selector, time: 200, transition: @tailwind_hide)
      {:flint, :show} -> JS.show(js, to: selector, time: 300, transition: @flint_show)
      {:flint, :hide} -> JS.hide(js, to: selector, time: 200, transition: @flint_hide)
      _ -> if(kind == :show, do: JS.show(js, to: selector), else: JS.hide(js, to: selector))
    end
  end

  defp css do
    case Application.get_env(:flint_ui, :helpers, []) |> Keyword.get(:css, :flint) do
      mode when mode in [:tailwind, :flint, :none] -> mode
      _ -> :flint
    end
  end

  defp translate_with_gettext(message, opts) do
    with backend when is_atom(backend) <- Application.get_env(:flint_ui, :gettext_backend),
         true <- Code.ensure_loaded?(Gettext) do
      domain = Application.get_env(:flint_ui, :gettext_domain, "errors")

      if count = opts[:count] do
        apply(Gettext, :dngettext, [backend, domain, message, message, count, opts])
      else
        apply(Gettext, :dgettext, [backend, domain, message, opts])
      end
    else
      _ -> interpolate(message, opts)
    end
  end

  defp interpolate(message, opts) do
    Enum.reduce(opts, message, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end
end
