defmodule FlintUIDocs.SnippetUtilities do
  @moduledoc """
  Translates `fl-*` utility classes in HEEx snippets to Tailwind CSS
  equivalents, so copy-pasteable code can target either utility system.

  The mapping derives from the FlintUI utility definitions: spacing tokens
  align with Tailwind's scale (`--fl-spacing: 0.25rem`), and font sizes match
  Tailwind's defaults. Theme-dependent colors use Tailwind's gray scale with
  dark mode variants as a reasonable approximation.

  Any module that generates copy-pasteable HEEx can call `to_tailwind/1` on
  the finished snippet string.
  """

  # Longest-match first so `fl-border-default` wins over `fl-border`.
  # `fl-cluster` maps without `items-center` because snippets pair it with
  # `fl-items-center` explicitly; including it here would duplicate the class.
  @tailwind_map %{
    "fl-stack" => "flex flex-col",
    "fl-cluster" => "flex flex-wrap",
    "fl-grid" => "grid grid-cols-[repeat(auto-fit,minmax(min(100%,20ch),1fr))]",
    "fl-gap-xs" => "gap-1",
    "fl-gap-sm" => "gap-2",
    "fl-gap-md" => "gap-3",
    "fl-gap-lg" => "gap-4",
    "fl-p-md" => "p-3",
    "fl-mt-md" => "mt-3",
    "fl-items-center" => "items-center",
    "fl-justify-between" => "justify-between",
    "fl-text-xs" => "text-xs",
    "fl-text-sm" => "text-sm",
    "fl-text-2xl" => "text-2xl",
    "fl-text-muted" => "text-gray-500 dark:text-gray-400",
    "fl-text-toned" => "text-gray-600 dark:text-gray-300",
    "fl-font-medium" => "font-medium",
    "fl-font-bold" => "font-bold",
    "fl-font-semibold" => "font-semibold",
    "fl-font-mono" => "font-mono",
    "fl-uppercase" => "uppercase",
    "fl-hidden" => "hidden",
    "fl-rounded-md" => "rounded-md",
    "fl-border" => "border",
    "fl-border-default" => "border-gray-200 dark:border-gray-700",
    "fl-bg-subtle" => "bg-gray-50 dark:bg-gray-900"
  }

  @doc """
  Rewrites `fl-*` utility classes in a HEEx string as Tailwind CSS equivalents.

  Classes not in the mapping are left unchanged. CSS variable references
  (`var(--fl-*)`) are not utility classes and are never touched.
  """
  def to_tailwind(snippet) when is_binary(snippet) do
    @tailwind_map
    |> Enum.sort_by(fn {fl, _tw} -> -String.length(fl) end)
    |> Enum.reduce(snippet, fn {fl, tw}, acc ->
      String.replace(acc, ~r/\b#{Regex.escape(fl)}\b/, tw)
    end)
  end

  def to_tailwind(other), do: other
end
