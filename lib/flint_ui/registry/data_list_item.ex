defmodule FlintUI.Registry.DataListItem do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :data_list_item,
      base: FlintUI.Base.DataListItem,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add data_list_item",
      css: "styled/data_list_item.css",
      tokens: [:spacing],
      related: [:data_list],
      slots: [],
      props: []
    }
  end
end
