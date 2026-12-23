defmodule FlintUI.Registry.List do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :list,
      base: FlintUI.Base.List,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add list",
      css: "styled/list.css",
      tokens: [:spacing],
      related: [:item, :item_group],
      slots: [],
      props: []
    }
  end
end
