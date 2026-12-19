defmodule FlintUI.IconsTest do
  use ExUnit.Case, async: false

  alias FlintUI.Icons

  @nuxt_keys ~w(
    arrow_down arrow_left arrow_right arrow_up caution check
    chevron_double_left chevron_double_right chevron_down chevron_left chevron_right chevron_up
    close copy copy_check dark drag edit ellipsis error external eye eye_off file folder
    folder_open hash info light loading menu minus panel_close panel_open plus reload search
    stop star success system tip trash upload warning
  )a

  setup do
    app_icons = Application.get_env(:flint_ui, :app_icons)
    icon_set = Application.get_env(:flint_ui, :icon_set)
    icon_sets = Application.get_env(:flint_ui, :icon_sets)

    on_exit(fn ->
      restore(:app_icons, app_icons)
      restore(:icon_set, icon_set)
      restore(:icon_sets, icon_sets)
    end)

    Application.put_env(:flint_ui, :icon_sets, [:heroicons, :lucide_icons, :phosphor_icons])

    :ok
  end

  test "exposes the Nuxt vocabulary plus FlintUI's user key" do
    assert Enum.all?(@nuxt_keys, &Map.has_key?(Icons.app_icons(), &1))
    assert :user in Icons.app_icon_keys()
  end

  test "every built-in app icon has a mapping for every UI set" do
    assert Icons.app_icon_gaps() == %{}
  end

  test "maps semantic keys to glyph names for every UI set" do
    assert Icons.semantic()[:close][:lucide_icons] == "x"
    assert Icons.semantic()[:close][:heroicons] == "x-mark"
    assert Icons.semantic()[:close][:phosphor_icons] == "x-duotone"
    assert Icons.semantic()[:caution][:lucide_icons] == "circle-exclamation-point"
    assert Icons.semantic()[:warning][:heroicons] == "exclamation-triangle"
    assert Icons.semantic()[:reload][:phosphor_icons] == "arrow-counter-clockwise-duotone"
  end

  test "merges application icon mappings from config" do
    Application.put_env(:flint_ui, :app_icons, %{
      card: %{
        lucide_icons: "credit-card",
        heroicons: "credit-card",
        phosphor_icons: "credit-card"
      }
    })

    assert Icons.semantic()[:card][:heroicons] == "credit-card"
    assert Icons.semantic()[:card][:lucide_icons] == "credit-card"
    assert Icons.icon_name(:card) == "fl-icon-card"
  end

  test "resolves the default semantic set with Lucide as the fallback" do
    assert Icons.resolve_default([:heroicons, :phosphor_icons], :heroicons) ==
             :heroicons

    assert Icons.resolve_default([:heroicons, :phosphor_icons], :missing) == :heroicons
    assert Icons.resolve_default([:heroicons, :lucide_icons], :missing) == :lucide_icons
  end

  test "exposes every app-level icon through a CSS alias" do
    Application.put_env(:flint_ui, :app_icons, %{card: %{lucide_icons: "credit-card"}})

    assert Icons.semantic_keys() == Icons.app_icon_keys()
    assert Enum.all?(Icons.semantic_keys(), &Icons.icon_name/1)
    assert Icons.icon_name(:search) == "fl-icon-search"
    assert Icons.icon_name(:chevron_left) == "fl-icon-chevron-left"
    assert Icons.icon_name(:card) == "fl-icon-card"
    assert Icons.icon_name(:not_an_icon) == nil
  end

  test "uses kebab-case CSS classes for snake_case semantic keys" do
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
    refute css =~ "chevron_left"
  end

  test "generates CSS aliases for configured app icons" do
    Application.put_env(:flint_ui, :app_icons, %{card: %{lucide_icons: "credit-card"}})

    dir =
      Path.join(
        System.tmp_dir!(),
        "flint-icons-app-test-#{System.unique_integer([:positive])}"
      )

    File.mkdir_p!(dir)
    on_exit(fn -> File.rm_rf!(dir) end)

    File.write!(
      Path.join(dir, "credit-card.svg"),
      ~s(<svg xmlns="http://www.w3.org/2000/svg"></svg>)
    )

    css =
      Icons.generate_semantic_css(
        sets: [:lucide_icons],
        default: :lucide_icons,
        source_dirs: %{lucide_icons: dir}
      )

    assert css =~ ".fl-icon-card"
    assert css =~ "--fl-icon-card"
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

  test "limits semantic aliases to configured sets" do
    Application.put_env(:flint_ui, :icon_sets, [:lucide_icons])

    assert Icons.supported_semantic_sets() == [:lucide_icons]
  end

  test "rejects unsupported semantic sets in the icon_sets config" do
    Application.put_env(:flint_ui, :icon_sets, [:lucide_icons, :flag_icons])

    assert_raise ArgumentError, ~r/icon_sets contains unsupported sets/, fn ->
      Icons.supported_semantic_sets()
    end
  end

  defp restore(key, nil), do: Application.delete_env(:flint_ui, key)
  defp restore(key, value), do: Application.put_env(:flint_ui, key, value)
end
