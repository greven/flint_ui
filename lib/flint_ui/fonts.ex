defmodule FlintUI.Fonts do
  @moduledoc """
  The registry of selectable typefaces.

  Each entry carries an `id` (the value preset codes encode), a `label`, the
  `roles` it can fill (`:body`, `:heading`, `:code`), the CSS `stack` the
  theme emits for it, and an optional Google Fonts `stylesheet` an app loads
  when the font is used. System fonts have no stylesheet; their stacks are
  plain system stacks.

  The catalog order is significant: `options/1` preserves it, and the preset
  value lists in `FlintUI.Preset` mirror it (enforced by `FlintUI.FontsTest`),
  so dropdown order matches encoding order. Append new fonts at the end of
  both.
  """

  @google_fonts "https://fonts.googleapis.com/css2?family="

  @catalog [
    %{
      id: "system",
      label: "System",
      roles: [:body, :heading],
      stack: nil,
      stylesheet: nil
    },
    %{
      id: "inter",
      label: "Inter",
      roles: [:body, :heading],
      stack: ~s("Inter", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Inter:wght@400..700&display=swap"
    },
    %{
      id: "geist",
      label: "Geist",
      roles: [:body, :heading],
      stack: ~s("Geist", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Geist:wght@400..700&display=swap"
    },
    %{
      id: "instrument-sans",
      label: "Instrument Sans",
      roles: [:body, :heading],
      stack: ~s("Instrument Sans", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Instrument+Sans:wght@400..700&display=swap"
    },
    %{
      id: "public-sans",
      label: "Public Sans",
      roles: [:body, :heading],
      stack: ~s("Public Sans", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Public+Sans:wght@400..700&display=swap"
    },
    %{
      id: "dm-sans",
      label: "DM Sans",
      roles: [:body, :heading],
      stack: ~s("DM Sans", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "DM+Sans:wght@400..700&display=swap"
    },
    %{
      id: "figtree",
      label: "Figtree",
      roles: [:body, :heading],
      stack: ~s("Figtree", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Figtree:wght@400..700&display=swap"
    },
    %{
      id: "ibm-plex-sans",
      label: "IBM Plex Sans",
      roles: [:body, :heading],
      stack: ~s("IBM Plex Sans", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "IBM+Plex+Sans:wght@400..700&display=swap"
    },
    %{
      id: "space-grotesk",
      label: "Space Grotesk",
      roles: [:body, :heading],
      stack: ~s("Space Grotesk", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Space+Grotesk:wght@400..700&display=swap"
    },
    %{
      id: "bricolage-grotesque",
      label: "Bricolage Grotesque",
      roles: [:body, :heading],
      stack: ~s("Bricolage Grotesque", ui-sans-serif, system-ui, sans-serif),
      stylesheet: @google_fonts <> "Bricolage+Grotesque:wght@400..700&display=swap"
    },
    %{
      id: "fraunces",
      label: "Fraunces",
      roles: [:body, :heading],
      stack: ~s("Fraunces", ui-serif, Georgia, serif),
      stylesheet: @google_fonts <> "Fraunces:wght@400..700&display=swap"
    },
    %{
      id: "newsreader",
      label: "Newsreader",
      roles: [:body, :heading],
      stack: ~s("Newsreader", ui-serif, Georgia, serif),
      stylesheet: @google_fonts <> "Newsreader:wght@400..700&display=swap"
    },
    %{
      id: "system-mono",
      label: "System Mono",
      roles: [:body, :heading, :code],
      stack:
        ~s(ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", "Courier New", monospace),
      stylesheet: nil
    },
    %{
      id: "jetbrains-mono",
      label: "JetBrains Mono",
      roles: [:code],
      stack: ~s("JetBrains Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace),
      stylesheet: @google_fonts <> "JetBrains+Mono:wght@400..700&display=swap"
    },
    %{
      id: "geist-mono",
      label: "Geist Mono",
      roles: [:code],
      stack: ~s("Geist Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace),
      stylesheet: @google_fonts <> "Geist+Mono:wght@400..700&display=swap"
    },
    %{
      id: "ibm-plex-mono",
      label: "IBM Plex Mono",
      roles: [:code],
      stack: ~s("IBM Plex Mono", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace),
      stylesheet: @google_fonts <> "IBM+Plex+Mono:wght@400;500;600;700&display=swap"
    },
    %{
      id: "fira-code",
      label: "Fira Code",
      roles: [:code],
      stack: ~s("Fira Code", ui-monospace, SFMono-Regular, Menlo, Consolas, monospace),
      stylesheet: @google_fonts <> "Fira+Code:wght@400..700&display=swap"
    }
  ]

  def catalog, do: @catalog

  @doc "The selectable fonts for a role, in catalog order."
  def options(role) do
    @catalog
    |> Enum.filter(&(role in &1.roles))
    |> Enum.map(fn font ->
      label = if role == :heading and font.id == "system", do: "Inherit", else: font.label
      %{value: font.id, label: label}
    end)
  end

  @doc "The font `id`, its stack, and its stylesheet, for client-side appliers."
  def client_catalog do
    Map.new(@catalog, fn font ->
      {font.id, %{stack: font.stack, stylesheet: font.stylesheet}}
    end)
  end

  @doc "The CSS stack for a font `id`, or `nil` for the system default."
  def stack(id) do
    case Enum.find(@catalog, &(&1.id == id)) do
      nil -> nil
      font -> font.stack
    end
  end

  @doc "The stylesheet URL for a font `id`, if it is a downloadable font."
  def stylesheet(id) do
    case Enum.find(@catalog, &(&1.id == id)) do
      nil -> nil
      font -> font.stylesheet
    end
  end
end
