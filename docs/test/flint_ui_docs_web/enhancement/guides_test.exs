defmodule FlintUIDocsWeb.Enhancement.GuidesTest do
  use ExUnit.Case, async: true

  alias FlintUIDocsWeb.Enhancement.Guides
  alias FlintUIDocsWeb.Enhancement.Guides.{Forms, Quickstart}

  test "guide modules follow the naming convention and declare canonical examples" do
    assert Guides.registry("quickstart") == Quickstart
    assert Guides.registry("forms") == Forms
    assert Guides.registry("introduction") == nil

    assert Guides.get("quickstart", "counter-basic") == %{
             module: Quickstart,
             example_id: "counter-basic"
           }

    assert Guides.get("forms", "counter-basic") == nil
    assert Quickstart.examples() == ["counter-basic"]
    assert Forms.examples() == ["form-validation-basic"]
  end

  test "init builds isolated state for each canonical example" do
    assert Guides.init("quickstart") == %{"counter-basic" => %{count: 0}}
    assert Guides.init("introduction") == %{}

    assert %{
             "form-validation-basic" => %{
               form: %Phoenix.HTML.Form{},
               status: ""
             }
           } = Guides.init("forms")
  end

  test "the convention and all default example renders validate" do
    assert :ok = Guides.validate()
    assert :ok = Guides.validate_module(Quickstart)
    assert :ok = Guides.validate_module(Forms)
  end
end
