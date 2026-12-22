defmodule FlintUI.PromptTest do
  use ExUnit.Case, async: false

  alias FlintUI.Prompt

  setup do
    previous = Mix.shell()
    Mix.shell(Mix.Shell.Process)

    on_exit(fn -> Mix.shell(previous) end)
  end

  defp answer(input), do: send(self(), {:mix_shell_input, :prompt, input})

  test "header prints the title" do
    Prompt.header("FlintUI setup")
    assert_received {:mix_shell, :info, ["FlintUI setup"]}
  end

  test "step prints an indicator" do
    Prompt.step(1, 2)
    assert_received {:mix_shell, :info, ["Step 1 of 2"]}
  end

  test "hint prints plain text in tests" do
    Prompt.hint("Enter numbers")
    assert_received {:mix_shell, :info, ["Enter numbers"]}
  end

  test "summary falls back to a plain list in tests" do
    Prompt.summary("Your setup", [{"Tailwind", "yes"}, {"Icon sets", "Lucide"}])
    assert_received {:mix_shell, :info, ["Your setup:"]}
    assert_received {:mix_shell, :info, ["  Tailwind: yes"]}
    assert_received {:mix_shell, :info, ["  Icon sets: Lucide"]}
  end

  test "multiselect marks default options in the menu" do
    answer("1")
    Prompt.multiselect("Pick", [{"A", :a}, {"B", :b}], [:b])
    assert_received {:mix_shell, :info, ["  2. B (default)"]}
  end

  test "confirm takes the default on empty input" do
    answer("")
    assert Prompt.confirm("Continue?") == true

    answer("")
    assert Prompt.confirm("Continue?", false) == false
  end

  test "confirm parses y/yes/n/no case-insensitively" do
    for {input, expected} <- [{"y", true}, {"YES", true}, {"n", false}, {"No", false}] do
      answer(input)
      assert Prompt.confirm("Continue?") == expected
    end
  end

  test "confirm re-asks on invalid input" do
    answer("maybe")
    answer("y")

    assert Prompt.confirm("Continue?") == true
    assert_received {:mix_shell, :prompt, ["Continue? [Y/n]"]}
    assert_received {:mix_shell, :prompt, ["Continue? [Y/n]"]}
  end

  test "select prints a numbered menu and returns the chosen value" do
    answer("2")

    assert Prompt.select("Pick a mode", [{"Tailwind", :tailwind}, {"Plain CSS", :css}]) == :css
    assert_received {:mix_shell, :info, ["Pick a mode"]}
    assert_received {:mix_shell, :info, ["  1. Tailwind"]}
    assert_received {:mix_shell, :info, ["  2. Plain CSS"]}
  end

  test "select takes the default on empty input" do
    answer("")
    assert Prompt.select("Pick", [{"A", :a}, {"B", :b}], :b) == :b
  end

  test "select re-asks on out-of-range input" do
    answer("9")
    answer("1")

    assert Prompt.select("Pick", [{"A", :a}]) == :a
  end

  test "multiselect parses comma- and space-separated numbers in menu order" do
    answer("3, 1")

    options = [{"One", :one}, {"Two", :two}, {"Three", :three}]
    assert Prompt.multiselect("Pick", options) == [:one, :three]
  end

  test "multiselect dedupes repeated numbers" do
    answer("1, 1, 2")
    assert Prompt.multiselect("Pick", [{"A", :a}, {"B", :b}]) == [:a, :b]
  end

  test "multiselect takes the default on empty input" do
    answer("")
    assert Prompt.multiselect("Pick", [{"A", :a}], [:a]) == [:a]
  end

  test "multiselect accepts 'none' for an empty selection" do
    answer("none")
    assert Prompt.multiselect("Pick", [{"A", :a}], [:a]) == []
  end

  test "multiselect re-asks on invalid input" do
    answer("1, 99")
    answer("2")

    assert Prompt.multiselect("Pick", [{"A", :a}, {"B", :b}]) == [:b]
  end
end
