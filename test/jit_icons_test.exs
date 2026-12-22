defmodule FlintUI.JITIconsTest do
  use ExUnit.Case, async: false

  alias FlintUI.Icons
  alias FlintUI.JIT

  @svg ~s(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 3l9 4v5c0 5-4 9-9 9s-9-4-9-9V7z"/></svg>)

  setup do
    jit = Application.get_env(:flint_ui, :jit)

    root =
      Path.join(System.tmp_dir!(), "flint-jit-icons-#{System.unique_integer([:positive])}")

    hero_dir = Path.join(root, "heroicons/optimized")
    lucide_dir = Path.join(root, "lucide/icons")

    # `rules/3` reads every Heroicons variant directory and raises on an empty
    # one, so each needs at least one SVG.
    for variant <- ~w(24/outline 24/solid 20/solid 16/solid) do
      dir = Path.join(hero_dir, variant)
      File.mkdir_p!(dir)
      File.write!(Path.join(dir, "shield-check.svg"), @svg)
    end

    File.mkdir_p!(lucide_dir)
    File.write!(Path.join(lucide_dir, "plane.svg"), @svg)

    on_exit(fn ->
      File.rm_rf!(root)
      restore(:jit, jit)
    end)

    Application.put_env(:flint_ui, :jit,
      icon_source_dirs: %{heroicons: hero_dir, lucide_icons: lucide_dir}
    )

    :ok
  end

  defp config(plugins) do
    %{mode: :jit, runtime: true, sources: [], safelist: [], plugins: plugins, icon_sets: %{}}
  end

  test "a set plugin returns nil for another set's class so resolution falls through" do
    assert Icons.Heroicons.resolve("lucide-plane") == nil
    assert Icons.Lucide.resolve("hero-shield-check") == nil
  end

  test "compiles classes from multiple icon sets into one stylesheet" do
    css =
      JIT.compile_source(
        ~s(<i class="hero-shield-check lucide-plane"></i>),
        config([Icons.Heroicons, Icons.Lucide])
      )

    assert css =~ ".hero-shield-check {"
    assert css =~ ".lucide-plane {"
  end

  test "drops icon classes no installed set provides" do
    css =
      JIT.compile_source(
        ~s(<i class="lucide-missing"></i>),
        config([Icons.Heroicons, Icons.Lucide])
      )

    refute css =~ "lucide-missing"
  end

  test "semantic_dir points at the set's asset subdirectory, not the dep root" do
    assert Icons.semantic_dir(:heroicons) |> String.ends_with?("heroicons/optimized")
    assert Icons.semantic_dir(:lucide_icons) |> String.ends_with?("lucide_icons/icons")
    assert Icons.semantic_dir(:phosphor_icons) |> String.ends_with?("phosphor_icons/assets")
  end

  defp restore(key, nil), do: Application.delete_env(:flint_ui, key)
  defp restore(key, value), do: Application.put_env(:flint_ui, key, value)
end
