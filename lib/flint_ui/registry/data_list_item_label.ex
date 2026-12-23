defmodule FlintUI.Registry.DataListItemLabel do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :data_list_item_label,
      base: FlintUI.Base.DataListItemLabel,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add data_list_item_label",
      css: "styled/data_list_item_label.css",
      tokens: [:color, :font],
      related: [:data_list_item],
      slots: [],
      props: []
    }
  end
end
