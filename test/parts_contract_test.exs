defmodule FlintUI.PartsContractTest do
  use ExUnit.Case, async: true

  alias FlintUI.{PartsContract, TestDOM}

  defmodule Fake do
    def parts_attrs do
      [
        root: [
          %FlintUI.Meta.PartAttr{
            name: "[data-element]",
            value: "fake",
            description: "Identifies the component."
          },
          %FlintUI.Meta.PartAttr{
            name: "[data-part]",
            value: "root",
            description: "Identifies the root."
          }
        ],
        head_row: [
          %FlintUI.Meta.PartAttr{
            name: "[data-part]",
            value: "head-row",
            description: "A part whose hook differs from its key."
          },
          %FlintUI.Meta.PartAttr{
            name: "[data-declared]",
            value: "boolean",
            description: "Declared on the part."
          }
        ]
      ]
    end

    def states do
      [
        %FlintUI.Meta.State{
          name: "on",
          description: "The fake is on.",
          selector: ~s([data-element="fake"][data-on])
        }
      ]
    end
  end

  test "detects attributes emitted but not declared" do
    document = TestDOM.parse(~s(<div data-element="fake" data-part="root" data-rogue="1"></div>))

    assert_raise ExUnit.AssertionError, ~r/undeclared attributes: \["data-rogue"\]/, fn ->
      PartsContract.assert_emitted_declared(Fake, document)
    end
  end

  test "ignores caller attributes passed via ignore" do
    document = TestDOM.parse(~s(<div data-element="fake" data-part="root" class="caller"></div>))

    PartsContract.assert_emitted_declared(Fake, document, ignore: ["class"])
  end

  test "queries parts by their declared data-part value, not their key" do
    rogue =
      TestDOM.parse(
        ~s(<div data-element="fake" data-part="root"><span data-part="head-row" data-rogue="1"></span></div>)
      )

    assert_raise ExUnit.AssertionError, ~r/undeclared attributes: \["data-rogue"\]/, fn ->
      PartsContract.assert_emitted_declared(Fake, rogue)
    end

    clean =
      TestDOM.parse(
        ~s(<div data-element="fake" data-part="root"><span data-part="head-row" data-declared></span></div>)
      )

    PartsContract.assert_emitted_declared(Fake, clean)
  end

  test "state assertions check presence and absence" do
    on = TestDOM.parse(~s(<div data-element="fake" data-on></div>))
    off = TestDOM.parse(~s(<div data-element="fake"></div>))

    PartsContract.assert_state(Fake, on, "on")
    PartsContract.assert_state(Fake, off, "on", false)

    assert_raise ExUnit.AssertionError, fn -> PartsContract.assert_state(Fake, off, "on") end

    assert_raise ExUnit.AssertionError, fn ->
      PartsContract.assert_state(Fake, on, "on", false)
    end
  end
end
