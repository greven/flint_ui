defmodule FlintUI.IconsTest do
  use ExUnit.Case, async: false

  alias FlintUI.Icons

  @nuxt_keys ~w(
    arrowDown arrowLeft arrowRight arrowUp caution check
    chevronDoubleLeft chevronDoubleRight chevronDown chevronLeft chevronRight chevronUp
    close copy copyCheck dark drag edit ellipsis error external eye eyeOff file folder
    folderOpen hash info light loading menu minus panelClose panelOpen plus reload search
    stop star success system tip trash upload warning
  )a

  setup do
    app_icons = Application.get_env(:flint_ui, :app_icons)
    icon_set = Application.get_env(:flint_ui, :icon_set)

    on_exit(fn ->
      restore(:app_icons, app_icons)
      restore(:icon_set, icon_set)
    end)

    :ok
  end

  test "exposes the Nuxt vocabulary plus FlintUI's user key" do
    assert Enum.all?(@nuxt_keys, &Map.has_key?(Icons.app_icons(), &1))
    assert :user in Icons.app_icon_keys()
  end

  test "every built-in app icon has a mapping for every UI set" do
    assert Icons.app_icon_gaps() == %{}
  end

  test "resolves semantic keys to raw classes for the active set" do
    assert Icons.resolve(:close, :lucide_icons) == "lucide-x"
    assert Icons.resolve(:close, "heroicons") == "hero-x-mark"
    assert Icons.resolve(:close, :phosphor_icons) == "ph-x-duotone"
    assert Icons.resolve(:caution, :lucide_icons) == "lucide-circle-exclamation-point"
    assert Icons.resolve(:warning, :heroicons) == "hero-exclamation-triangle"
    assert Icons.resolve(:reload, :phosphor_icons) == "ph-arrow-counter-clockwise-duotone"
  end

  test "merges application icon mappings from config" do
    Application.put_env(:flint_ui, :app_icons, %{
      card: %{
        lucide_icons: "credit-card",
        heroicons: "credit-card",
        phosphor_icons: "credit-card"
      }
    })

    assert Icons.resolve(:card, :heroicons) == "hero-credit-card"
    assert Icons.resolve(:card, :lucide_icons) == "lucide-credit-card"
  end

  test "falls back to the configured default set when a mapping is missing" do
    Application.put_env(:flint_ui, :icon_set, :heroicons)
    Application.put_env(:flint_ui, :app_icons, %{badge: %{heroicons: "check-badge"}})

    assert Icons.resolve(:badge, :phosphor_icons) == "hero-check-badge"
  end

  test "keeps app-level icons out of the CSS alias layer" do
    refute Map.has_key?(Icons.semantic(), :card)
    refute Map.has_key?(Icons.semantic(), :key)
    refute Map.has_key?(Icons.semantic(), :inbox)
    refute Map.has_key?(Icons.semantic(), :spinner)
    refute Map.has_key?(Icons.semantic(), :refresh)
    assert Map.has_key?(Icons.semantic(), :chevronLeft)
  end

  test "returns a nil class for an unknown icon and raises with resolve!/2" do
    assert Icons.resolve(:not_an_icon, :lucide_icons) == nil

    assert_raise ArgumentError, ~r/cannot resolve app icon/, fn ->
      Icons.resolve!(:not_an_icon, :lucide_icons)
    end
  end

  test "uses kebab-case CSS classes for camelCase semantic keys" do
    dir =
      Path.join(
        System.tmp_dir!(),
        "flint-icons-test-#{System.unique_integer([:positive])}"
      )

    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf!(dir) end)

    File.write!(
      Path.join(dir, "chevron-left.svg"),
      ~s(<svg xmlns="http://www.w3.org/2000/svg"></svg>)
    )

    css =
      Icons.generate_semantic_css(
        sets: [:lucide_icons],
        default: :lucide_icons,
        source_dirs: %{lucide_icons: dir}
      )

    assert css =~ ".fl-icon-chevron-left"
    assert css =~ "--fl-icon-chevron-left"
    refute css =~ "chevronLeft"
  end

  test "uses the Phosphor weight selected by the mapping suffix" do
    dir =
      Path.join(
        System.tmp_dir!(),
        "flint-icons-phosphor-test-#{System.unique_integer([:positive])}"
      )

    Path.join(dir, "duotone") |> File.mkdir_p!()
    on_exit(fn -> File.rm_rf!(dir) end)

    File.write!(
      Path.join([dir, "duotone", "x-duotone.svg"]),
      ~s(<svg xmlns="http://www.w3.org/2000/svg"><path d="duotone-path"/></svg>)
    )

    css =
      Icons.generate_semantic_css(
        sets: [:phosphor_icons],
        default: :phosphor_icons,
        source_dirs: %{phosphor_icons: dir}
      )

    assert css =~ ".fl-icon-close"
    assert css =~ "duotone-path"
  end

  defp restore(key, nil), do: Application.delete_env(:flint_ui, key)
  defp restore(key, value), do: Application.put_env(:flint_ui, key, value)
end
