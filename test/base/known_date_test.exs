defmodule FlintUI.Base.KnownDateTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.known_date id="dob" name="date_of_birth" label="Date of birth" value="2007-03-27" />
      """
    end

    def empty(assigns) do
      ~H"""
      <.known_date id="dob" name="date_of_birth" label="Date of birth" />
      """
    end

    def us_locale(assigns) do
      ~H"""
      <.known_date id="dob" name="date_of_birth" label="Date of birth" locale="en-US" />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.known_date
        id="dob"
        name="date_of_birth"
        label="Date of birth"
        description="As printed on the passport."
        help="For example, 27 3 2007"
        errors={["is invalid"]}
      />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.known_date id="dob" name="date_of_birth" label="Date of birth" value="2007-03-27" disabled />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a labeled group with the three fields in European order by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="known_date"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-order") == "dmy"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.KnownDate"
    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "aria-labelledby") == "dob-label"

    fields =
      document
      |> TestDOM.query(~s([data-part="field"]))
      |> Enum.flat_map(&LazyHTML.attribute(&1, "data-field"))

    assert fields == ["day", "month", "year"]
  end

  test "derives part ids and values from the ISO value" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, ~s([data-part="control"][data-field="day"]), "id") == "dob-day"
    assert TestDOM.attr(document, ~s([data-part="control"][data-field="day"]), "value") == "27"
    assert TestDOM.attr(document, ~s([data-part="control"][data-field="month"]), "value") == "03"
    assert TestDOM.attr(document, ~s([data-part="control"][data-field="year"]), "value") == "2007"
  end

  test "submits one canonical ISO value through the hidden input" do
    document = render(&TestComponent.default/1)
    hidden = ~s([data-part="value"])

    assert TestDOM.attr(document, hidden, "type") == "hidden"
    assert TestDOM.attr(document, hidden, "name") == "date_of_birth"
    assert TestDOM.attr(document, hidden, "value") == "2007-03-27"
  end

  test "disables the hidden input while the date is incomplete" do
    document = render(&TestComponent.empty/1)
    hidden = ~s([data-part="value"])

    assert TestDOM.attr(document, hidden, "value") == nil
    assert TestDOM.attr(document, hidden, "disabled") == ""
  end

  test "locale selects the field order" do
    document = render(&TestComponent.us_locale/1)

    assert TestDOM.attr(document, ~s([data-element="known_date"]), "data-order") == "mdy"

    fields =
      document
      |> TestDOM.query(~s([data-part="field"]))
      |> Enum.flat_map(&LazyHTML.attribute(&1, "data-field"))

    assert fields == ["month", "day", "year"]
  end

  test "links the description, help, and errors from every part" do
    document = render(&TestComponent.with_errors/1)
    root = ~s([data-element="known_date"])

    assert TestDOM.attr(document, root, "data-invalid") == ""
    assert TestDOM.attr(document, root, "aria-invalid") == "true"

    for field <- ~w(day month year) do
      control = ~s([data-part="control"][data-field="#{field}"])
      assert TestDOM.attr(document, control, "aria-invalid") == "true"
      describedby = TestDOM.attr(document, control, "aria-describedby")
      assert describedby =~ "dob-description"
      assert describedby =~ "dob-help"
      assert describedby =~ "dob-error-1"
    end
  end

  test "puts the native disabled attribute on every part when disabled" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="known_date"])

    assert TestDOM.attr(document, root, "data-disabled") == ""

    for field <- ~w(day month year) do
      assert TestDOM.attr(document, ~s([data-part="control"][data-field="#{field}"]), "disabled") ==
               ""
    end

    assert TestDOM.attr(document, ~s([data-part="value"]), "disabled") == ""
  end
end
