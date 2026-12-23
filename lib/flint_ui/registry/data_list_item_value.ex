defmodule FlintUI.Registry.DataListItemValue do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :data_list_item_value,
      base: FlintUI.Base.DataListItemValue,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add data_list_item_value",
      css: "styled/data_list_item_value.css",
      tokens: [:color, :font],
      related: [:data_list_item],
      slots: [],
      props: []
    }
  end
end
