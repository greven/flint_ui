defmodule FlintUI.PresetTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias FlintUI.Preset

  test "encodes defaults as the zero code" do
    assert Preset.encode(Preset.defaults()) == "a0"
    assert Preset.decode("a0") == Preset.defaults()
  end

  test "round-trips every value for every field" do
    for field <- Map.keys(Preset.defaults()), value <- Preset.values(field) do
      settings = Map.put(Preset.defaults(), field, value)
      assert Preset.decode(Preset.encode(settings)) == settings
    end
  end

  test "changes the code for every field" do
    default = Preset.encode(Preset.defaults())

    for field <- Map.keys(Preset.defaults()) do
      [value | _] = Preset.values(field) -- [Map.fetch!(Preset.defaults(), field)]
      assert Preset.encode(Map.put(Preset.defaults(), field, value)) != default
    end
  end

  test "rejects malformed codes" do
    assert Preset.decode(nil) == nil
    assert Preset.decode("") == nil
    assert Preset.decode("a") == nil
    assert Preset.decode("z0") == nil
    assert Preset.decode("a-") == nil
    assert Preset.decode("a" <> String.duplicate("0", 20)) == nil
  end

  test "encodes the same settings deterministically" do
    settings = %{Preset.defaults() | theme: "mono", scheme: "dark", size: "lg", primary: "violet"}
    assert Preset.encode(settings) == Preset.encode(settings)
  end

  test "every field at its last value still fits the code format" do
    settings = Map.new(Preset.fields(), fn field -> {field.key, List.last(field.values)} end)
    code = Preset.encode(settings)

    assert String.length(code) <= Preset.max_code_length()
    assert Preset.decode(code) == settings
  end

  test "the flint.preset task prints a preset code" do
    output =
      capture_io(fn ->
        Mix.Tasks.Flint.Preset.run([
          "--theme",
          "mono",
          "--scheme",
          "dark",
          "--button-depth",
          "false"
        ])
      end)

    code = String.trim(output)
    assert String.starts_with?(code, "a")

    decoded = Preset.decode(code)
    assert decoded.theme == "mono"
    assert decoded.scheme == "dark"
    assert decoded.button_depth == "false"
    assert decoded.size == "md"
  end

  test "the flint.preset task rejects unknown values" do
    assert_raise Mix.Error, ~r/Invalid --theme/, fn ->
      Mix.Tasks.Flint.Preset.run(["--theme", "nope"])
    end
  end
end
