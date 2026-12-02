defmodule FlintUI.Base.RelativeTimeTest do
  use ExUnit.Case, async: false

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def example(assigns) do
      ~H"""
      <.relative_time
        at={@at}
        now={@now}
        format={@format}
        numeric={@numeric}
        locale={@locale}
        class={@class}
        data-role="test"
      />
      """
    end

    def lang_example(assigns) do
      ~H"""
      <.relative_time at={@at} now={@now} lang="pt-BR" />
      """
    end
  end

  defmodule Formatter do
    def format(opts) do
      send(self(), {:relative_time_formatter, opts})
      "custom phrase"
    end

    def tagged(_opts, suffix), do: {:ok, "custom phrase " <> suffix}
  end

  @now ~U[2024-06-15 12:00:00Z]

  @defaults %{
    at: @now,
    now: @now,
    format: "long",
    numeric: "auto",
    locale: nil,
    class: nil
  }

  setup do
    previous = Application.get_env(:flint_ui, :relative_time)

    on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:flint_ui, :relative_time)
        value -> Application.put_env(:flint_ui, :relative_time, value)
      end
    end)

    :ok
  end

  defp render(overrides \\ %{}) do
    render_component(&TestComponent.example/1, Map.merge(@defaults, Map.new(overrides)))
    |> LazyHTML.from_fragment()
  end

  defp root(html), do: LazyHTML.query(html, ~s([data-element="relative_time"]))
  defp attr(html, name), do: LazyHTML.attribute(root(html), name)
  defp phrase(html), do: root(html) |> LazyHTML.text() |> String.trim()

  defp at(offset, unit), do: DateTime.add(@now, offset, unit)

  test "renders a native time root with the canonical timestamp" do
    html = render(at: at(-3, :hour))

    assert LazyHTML.tag(root(html)) == ["time"]
    assert attr(html, "data-element") == ["relative_time"]
    assert attr(html, "data-part") == ["root"]
    assert attr(html, "datetime") == ["2024-06-15T09:00:00Z"]
    assert phrase(html) == "3 hours ago"
  end

  test "renders now, past, and future phrases" do
    assert phrase(render(at: @now)) == "now"
    assert phrase(render(at: at(-30, :second))) == "30 seconds ago"
    assert phrase(render(at: at(-1, :minute))) == "1 minute ago"
    assert phrase(render(at: at(-2, :hour))) == "2 hours ago"
    assert phrase(render(at: at(3, :day))) == "in 3 days"
  end

  test "uses the largest whole unit" do
    assert phrase(render(at: at(-59, :minute))) == "59 minutes ago"
    assert phrase(render(at: at(-60, :minute))) == "1 hour ago"
    assert phrase(render(at: at(-86_399, :second))) == "23 hours ago"
    assert phrase(render(at: at(-86_400, :second))) == "yesterday"
  end

  test "uses named forms with numeric auto" do
    assert phrase(render(at: at(-1, :day))) == "yesterday"
    assert phrase(render(at: at(1, :day))) == "tomorrow"
    assert phrase(render(at: at(-7, :day))) == "last week"
    assert phrase(render(at: at(7, :day))) == "next week"
    assert phrase(render(at: at(-2_629_800, :second))) == "last month"
    assert phrase(render(at: at(2_629_800, :second))) == "next month"
    assert phrase(render(at: at(-31_557_600, :second))) == "last year"
    assert phrase(render(at: at(31_557_600, :second))) == "next year"
  end

  test "numeric always renders a number" do
    assert phrase(render(at: at(-1, :day), numeric: "always")) == "1 day ago"
    assert phrase(render(at: at(1, :day), numeric: "always")) == "in 1 day"
    assert phrase(render(at: at(-7, :day), numeric: "always")) == "1 week ago"
  end

  test "renders long, short, and narrow styles" do
    assert phrase(render(at: at(-3, :hour))) == "3 hours ago"
    assert phrase(render(at: at(-3, :hour), format: "short")) == "3 hr. ago"
    assert phrase(render(at: at(-3, :hour), format: "narrow")) == "3h ago"
    assert phrase(render(at: at(3, :hour), format: "narrow")) == "in 3h"
    assert phrase(render(at: at(-2, :hour), format: "short")) == "2 hr. ago"
    assert phrase(render(at: at(-2, :day), format: "short")) == "2 days ago"
    assert phrase(render(at: at(-1, :day), format: "short", numeric: "always")) == "1 day ago"
  end

  test "accepts Date, NaiveDateTime, and ISO 8601 values" do
    assert phrase(render(at: ~D[2024-06-14])) == "yesterday"
    assert phrase(render(at: ~N[2024-06-15 09:00:00])) == "3 hours ago"
    assert phrase(render(at: "2024-06-15T09:00:00Z")) == "3 hours ago"
  end

  test "renders the time element's datetime from a Date as midnight UTC" do
    assert render(at: ~D[2024-06-14]) |> attr("datetime") == ["2024-06-14T00:00:00Z"]
  end

  test "applies class and forwards global attributes" do
    html = render(class: "text-sm", locale: "fr")

    assert attr(html, "class") == ["text-sm"]
    assert attr(html, "data-role") == ["test"]
    assert attr(html, "lang") == ["fr"]
  end

  test "uses a lang global attribute when locale is not set" do
    html =
      render_component(&TestComponent.lang_example/1, %{at: at(-1, :hour), now: @now})
      |> LazyHTML.from_fragment()

    assert attr(html, "lang") == ["pt-BR"]
  end

  test "raises for an invalid at or now" do
    assert_raise ArgumentError, ~r/expected :at/, fn -> render(at: "not a date") end
    assert_raise ArgumentError, ~r/expected :now/, fn -> render(now: "not a date") end
    assert_raise ArgumentError, ~r/expected :at/, fn -> render(at: 123) end
  end

  test "delegates to the configured formatter" do
    Application.put_env(:flint_ui, :relative_time, {Formatter, :format})

    html = render(at: at(-3, :hour), format: "short", numeric: "always", locale: "fr")

    assert phrase(html) == "custom phrase"
    assert_received {:relative_time_formatter, opts}

    assert opts == %{
             at: ~U[2024-06-15 09:00:00Z],
             now: @now,
             format: :short,
             numeric: :always,
             locale: "fr"
           }
  end

  test "supports an MFA with extra arguments and an ok tuple" do
    Application.put_env(:flint_ui, :relative_time, {Formatter, :tagged, ["extra"]})

    assert phrase(render()) == "custom phrase extra"
  end

  test "supports a one-arity formatter function" do
    Application.put_env(:flint_ui, :relative_time, fn _opts -> "function phrase" end)

    assert phrase(render()) == "function phrase"
  end

  test "raises for an invalid formatter config or return" do
    Application.put_env(:flint_ui, :relative_time, :invalid)

    assert_raise ArgumentError, ~r/expected :relative_time/, fn -> render() end

    Application.put_env(:flint_ui, :relative_time, fn _opts -> :invalid end)

    assert_raise ArgumentError, ~r/expected the :relative_time formatter/, fn -> render() end
  end
end
