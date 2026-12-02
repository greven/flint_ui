defmodule FlintUI.Base.DateTest do
  use ExUnit.Case, async: false

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def example(assigns) do
      ~H"""
      <.date
        value={@value}
        format={@format}
        locale={@locale}
        class={@class}
        data-role="test"
      />
      """
    end

    def lang_example(assigns) do
      ~H"""
      <.date value={@value} lang="pt-BR" />
      """
    end
  end

  defmodule Formatter do
    def format(opts) do
      send(self(), {:date_formatter, opts})
      "custom date"
    end

    def tagged(_opts, suffix), do: {:ok, "custom date " <> suffix}
  end

  @defaults %{
    value: ~D[2024-06-15],
    format: "medium",
    locale: nil,
    class: nil
  }

  setup do
    previous = Application.get_env(:flint_ui, :date)

    on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:flint_ui, :date)
        value -> Application.put_env(:flint_ui, :date, value)
      end
    end)

    :ok
  end

  defp render(overrides \\ %{}) do
    render_component(&TestComponent.example/1, Map.merge(@defaults, Map.new(overrides)))
    |> LazyHTML.from_fragment()
  end

  defp root(html), do: LazyHTML.query(html, ~s([data-element="date"]))
  defp attr(html, name), do: LazyHTML.attribute(root(html), name)
  defp text(html), do: root(html) |> LazyHTML.text() |> String.trim()

  test "renders a native time root with the canonical timestamp" do
    html = render()

    assert LazyHTML.tag(root(html)) == ["time"]
    assert attr(html, "data-element") == ["date"]
    assert attr(html, "data-part") == ["root"]
    assert attr(html, "datetime") == ["2024-06-15"]
    assert text(html) == "Jun 15, 2024"
  end

  test "renders short, medium, long, and full styles" do
    assert render(format: "short") |> text() == "6/15/24"
    assert render(format: "medium") |> text() == "Jun 15, 2024"
    assert render(format: "long") |> text() == "June 15, 2024"
    assert render(format: "full") |> text() == "Saturday, June 15, 2024"
  end

  test "accepts DateTime, NaiveDateTime, and ISO 8601 values" do
    datetime = render(value: ~U[2024-06-15 09:00:00Z])
    assert datetime |> text() == "Jun 15, 2024"
    assert datetime |> attr("datetime") == ["2024-06-15T09:00:00Z"]

    naive = render(value: ~N[2024-06-15 09:00:00])
    assert naive |> text() == "Jun 15, 2024"
    assert naive |> attr("datetime") == ["2024-06-15T09:00:00"]

    assert render(value: "2024-06-15") |> attr("datetime") == ["2024-06-15"]
    assert render(value: "2024-06-15T09:00:00") |> text() == "Jun 15, 2024"
  end

  test "keeps the calendar date written in an ISO offset" do
    html = render(value: "2024-06-15T00:30:00+02:00")

    assert text(html) == "Jun 15, 2024"
    assert attr(html, "datetime") == ["2024-06-15T00:30:00+02:00"]
  end

  test "renders the locale as lang and forwards global attributes" do
    html = render(locale: "fr", class: "text-sm")

    assert attr(html, "lang") == ["fr"]
    assert attr(html, "class") == ["text-sm"]
    assert attr(html, "data-role") == ["test"]
  end

  test "uses a lang global attribute when locale is not set" do
    html =
      render_component(&TestComponent.lang_example/1, %{value: ~D[2024-06-15]})
      |> LazyHTML.from_fragment()

    assert attr(html, "lang") == ["pt-BR"]
  end

  test "raises for an invalid value" do
    assert_raise ArgumentError, ~r/expected :value/, fn ->
      render(value: "not a date")
    end

    assert_raise ArgumentError, ~r/expected :value/, fn -> render(value: 123) end
    assert_raise ArgumentError, ~r/expected :value/, fn -> render(value: nil) end
  end

  test "delegates to the configured formatter with the date part" do
    Application.put_env(:flint_ui, :date, {Formatter, :format})

    html = render(value: ~U[2024-06-15 09:00:00Z], format: "long", locale: "fr")

    assert text(html) == "custom date"
    assert_received {:date_formatter, opts}
    assert opts == %{value: ~D[2024-06-15], format: :long, locale: "fr"}
  end

  test "supports an MFA with extra arguments and an ok tuple" do
    Application.put_env(:flint_ui, :date, {Formatter, :tagged, ["extra"]})

    assert render() |> text() == "custom date extra"
  end

  test "raises for an invalid formatter config or return" do
    Application.put_env(:flint_ui, :date, :invalid)
    assert_raise ArgumentError, ~r/expected :date/, fn -> render() end

    Application.put_env(:flint_ui, :date, fn _opts -> :invalid end)
    assert_raise ArgumentError, ~r/expected the :date formatter/, fn -> render() end
  end
end
