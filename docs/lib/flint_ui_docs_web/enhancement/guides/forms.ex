defmodule FlintUIDocsWeb.Enhancement.Guides.Forms do
  @moduledoc false

  use FlintUIDocsWeb, :html

  @example_id "form-validation-basic"
  @initial %{"email" => "", "password" => ""}

  def examples, do: [@example_id]

  def init(@example_id), do: %{form: form(@initial, []), status: ""}

  def render(@example_id, assigns) do
    ~H"""
    <div class="docs-live-example fl-stack fl-gap-md" data-live-example="form-validation-basic">
      <.form
        id="forms-validation-demo"
        class="fl-stack fl-gap-md"
        for={@state.form}
        phx-change="validate"
        phx-submit="save"
      >
        <input type="hidden" name="example_id" value="form-validation-basic" />
        <.field_group>
          <.input
            field={@state.form[:email]}
            type="email"
            label="Email"
            autocomplete="email"
          />
          <.input
            field={@state.form[:password]}
            type="password"
            label="Password"
            autocomplete="new-password"
          />
        </.field_group>
        <.button type="submit">Create account</.button>
      </.form>
      <p id="forms-validation-status" role="status">{@state.status}</p>
    </div>
    """
  end

  def handle_event(@example_id, event, %{"account" => params}, state)
      when event in ["validate", "save"] and is_map(params) do
    errors = validation_errors(params)
    action = if event == "save", do: :save, else: :validate

    status =
      case {event, errors} do
        {"save", []} -> "Account created"
        {"save", _errors} -> "Fix the errors above"
        {"validate", []} -> "Looks good"
        {"validate", _errors} -> ""
      end

    {:ok, %{state | form: form(params, errors, action), status: status}}
  end

  def handle_event(_example_id, _event, _params, _state), do: :error

  defp form(params, errors, action \\ nil) do
    Phoenix.Component.to_form(params,
      as: :account,
      errors: errors,
      action: action
    )
  end

  defp validation_errors(params) do
    []
    |> put_error(:email, email_error(Map.get(params, "email", "")))
    |> put_error(:password, password_error(Map.get(params, "password", "")))
  end

  defp put_error(errors, _field, nil), do: errors
  defp put_error(errors, field, error), do: [{field, error} | errors]

  defp email_error(""), do: {"can't be blank", []}

  defp email_error(email) when is_binary(email) do
    if String.match?(email, ~r/^[^@\s]+@[^@\s]+$/), do: nil, else: {"must include @", []}
  end

  defp email_error(_email), do: {"is invalid", []}
  defp password_error(""), do: {"can't be blank", []}

  defp password_error(password) when is_binary(password) do
    if String.length(password) >= 8, do: nil, else: {"must be at least 8 characters", []}
  end

  defp password_error(_password), do: {"is invalid", []}
end
