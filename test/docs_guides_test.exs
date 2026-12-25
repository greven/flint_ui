defmodule FlintUI.Docs.GuidesTest do
  use ExUnit.Case, async: true

  alias FlintUI.Docs.{Guides, Links}

  test "the manifest defines the approved navigation in order" do
    assert Enum.map(Guides.all(), &{&1.id, &1.group, &1.order, &1.route}) == [
             {"introduction", "Getting Started", 1, "/docs/getting-started/introduction"},
             {"installation", "Getting Started", 2, "/docs/getting-started/installation"},
             {"quickstart", "Getting Started", 3, "/docs/getting-started/quickstart"},
             {"theming", "Guides", 4, "/docs/guides/theming"},
             {"forms", "Guides", 5, "/docs/guides/forms"},
             {"customization", "Guides", 6, "/docs/guides/customization"}
           ]

    assert Guides.groups() == [
             {"Getting Started", ["introduction", "installation", "quickstart"]},
             {"Guides", ["theming", "forms", "customization"]}
           ]
  end

  test "guide IDs and routes are unique and every source exists" do
    guides = Guides.all()

    assert Enum.all?(guides, &String.starts_with?(&1.route, "/docs/"))
    assert guides |> Enum.map(& &1.id) |> Enum.uniq() |> length() == length(guides)
    assert guides |> Enum.map(& &1.route) |> Enum.uniq() |> length() == length(guides)

    for guide <- guides do
      assert File.regular?(Path.expand("../" <> guide.source, __DIR__))
      assert {:ok, ^guide} = Guides.fetch(guide.id)
      assert Guides.from_source(guide.source) == guide
    end

    assert Guides.fetch("missing") == :error
  end

  test "ExDoc extras and groups come from the same manifest" do
    config = FlintUI.MixProject.project() |> Keyword.fetch!(:docs)
    extras = Keyword.fetch!(config, :extras)

    for guide <- Guides.all() do
      source = guide.source
      assert {^source, opts} = List.keyfind(extras, source, 0)
      assert opts[:filename] == guide.id
      assert opts[:title] == guide.title
      assert opts[:source] == guide.source
    end

    assert Keyword.fetch!(config, :groups_for_extras) == [
             {"Getting Started",
              ["guides/introduction.md", "guides/installation.md", "guides/quickstart.md"]},
             {"Guides", ["guides/theming.md", "guides/forms.md", "guides/customization.md"]}
           ]
  end

  test "canonical links resolve for both renderers" do
    assert Links.resolve("installation.md", :ex_doc) == {:ok, "installation.html"}

    assert Links.resolve("guides/installation.md#verify", :docs_app) ==
             {:ok, "/docs/getting-started/installation#verify"}

    assert Links.resolve("`FlintUI.Base.CheckboxGroup`", :ex_doc) ==
             {:ok, "FlintUI.Base.CheckboxGroup.html"}

    assert Links.resolve("FlintUI.Base.CheckboxGroup", :docs_app) ==
             {:ok, "/docs/components/checkbox_group"}
  end

  test "unknown and renderer-specific links are left alone" do
    assert Links.resolve("https://example.com/installation.md", :ex_doc) == :error
    assert Links.resolve("#section", :docs_app) == :error
    assert Links.resolve("missing.md", :ex_doc) == :error
    assert Links.resolve("FlintUI.Base.NotAComponent", :docs_app) == :error
    assert Links.resolve("/docs/components/checkbox", :ex_doc) == :error
    assert Links.resolve("installation.md", :unknown) == :error
  end
end
