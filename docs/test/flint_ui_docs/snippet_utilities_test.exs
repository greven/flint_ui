defmodule FlintUIDocs.SnippetUtilitiesTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.SnippetUtilities

  @quote <<34>>

  describe "to_tailwind/1" do
    test "replaces fl-* utilities with Tailwind equivalents" do
      assert SnippetUtilities.to_tailwind(~s{<div class="fl-stack fl-gap-md">}) ==
               ~s{<div class="flex flex-col gap-3">}
    end

    test "handles layout primitives" do
      input = ~s{<div class="fl-cluster fl-items-center fl-gap-sm">}
      expected = ~s{<div class="flex flex-wrap items-center gap-2">}
      assert SnippetUtilities.to_tailwind(input) == expected
    end

    test "handles typography utilities" do
      input = ~s{<span class="fl-text-xs fl-font-medium fl-text-muted fl-uppercase">}
      expected = ~s{<span class="text-xs font-medium text-gray-500 dark:text-gray-400 uppercase">}
      assert SnippetUtilities.to_tailwind(input) == expected
    end

    test "longest match wins (fl-border-default over fl-border)" do
      result = SnippetUtilities.to_tailwind(~s{class="fl-border-default"})
      assert result =~ "border-gray-200 dark:border-gray-700"
    end

    test "leaves unknown classes unchanged" do
      assert SnippetUtilities.to_tailwind(~s{<div class="custom-class fl-stack">}) ==
               ~s{<div class="custom-class flex flex-col">}
    end

    test "does not touch CSS variable references" do
      input = ~s{<div style="padding: var(--fl-shell-padding)">}
      assert SnippetUtilities.to_tailwind(input) == input
    end

    test "handles non-binary input gracefully" do
      assert SnippetUtilities.to_tailwind(nil) == nil
      assert SnippetUtilities.to_tailwind(123) == 123
    end

    test "no duplicate classes within a single class attribute" do
      result =
        SnippetUtilities.to_tailwind(~s{<div class="fl-cluster fl-items-center fl-gap-sm">})

      parts = String.split(result, @quote)
      classes = Enum.at(parts, 1)
      class_list = String.split(classes)
      assert length(class_list) == length(Enum.uniq(class_list))
    end
  end
end
