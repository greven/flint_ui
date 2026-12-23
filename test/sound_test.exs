defmodule FlintUI.SoundTest do
  use ExUnit.Case, async: true

  @recipes Path.join([__DIR__, "..", "assets", "src", "lib", "sound", "recipes.ts"])

  test "every documented cue exists in the synthesised recipes" do
    source = File.read!(@recipes)

    for name <- FlintUI.Sound.names() do
      assert Regex.match?(~r/^  #{Regex.escape(name)}:/m, source),
             "expected #{name} in assets/src/lib/sound/recipes.ts"
    end
  end

  test "every default cue names a real cue" do
    names = FlintUI.Sound.names()

    for kind <- [
          :click,
          :press,
          :release,
          :hover,
          :type,
          :enter,
          :exit,
          :change,
          :open,
          :close,
          :toggle_on,
          :toggle_off,
          :success,
          :error,
          :warning,
          :loading,
          :complete
        ] do
      assert FlintUI.Sound.default_for(kind) in names
    end
  end

  test "every cue belongs to a declared family" do
    families = MapSet.new(FlintUI.Sound.families(), & &1.id)

    for cue <- FlintUI.Sound.cues() do
      assert cue.family in families, "#{cue.name} has unknown family #{inspect(cue.family)}"
    end
  end

  test "families group every cue exactly once" do
    grouped = FlintUI.Sound.by_family() |> Enum.flat_map(& &1.cues) |> Enum.map(& &1.name)

    assert Enum.sort(grouped) == Enum.sort(FlintUI.Sound.names())
  end

  describe "sound_provider/1" do
    import Phoenix.LiveViewTest, only: [render_component: 2]

    defp render_provider(assigns \\ %{}) do
      render_component(&FlintUI.sound_provider/1, assigns)
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("[phx-hook]")
    end

    test "mounts the FlintUI.Sound hook on a hidden element" do
      root = render_provider()

      assert LazyHTML.attribute(root, "phx-hook") == ["FlintUI.Sound"]
      assert LazyHTML.attribute(root, "id") == ["flint-sound-provider"]
      assert LazyHTML.attribute(root, "hidden") == [""]
    end

    test "renders enabled as the string the hook compares against" do
      assert LazyHTML.attribute(render_provider(), "data-sound-enabled") == ["true"]

      assert LazyHTML.attribute(render_provider(%{enabled: false}), "data-sound-enabled") == [
               "false"
             ]
    end

    test "maps theme, volume, and reduced motion to data hooks" do
      root =
        render_provider(%{
          theme: "soft",
          volume: 0.5,
          reduced_motion: "allow",
          id: "player"
        })

      assert LazyHTML.attribute(root, "data-sound-theme") == ["soft"]
      assert LazyHTML.attribute(root, "data-sound-volume") == ["0.5"]
      assert LazyHTML.attribute(root, "data-sound-reduced-motion") == ["allow"]
      assert LazyHTML.attribute(root, "id") == ["player"]
    end

    test "omits volume when not set" do
      assert LazyHTML.attribute(render_provider(), "data-sound-volume") == []
    end
  end
end
