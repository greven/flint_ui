defmodule FlintUI.Registry.TimelineItem do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Entry}

  def entry do
    %Entry{
      name: :timeline_item,
      base: FlintUI.Base.TimelineItem,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add timeline_item",
      css: "styled/timeline_item.css",
      tokens: [:color, :font, :spacing, :radius],
      related: [:timeline],
      content_attrs: [
        Attr.new(
          name: :icon,
          type: :string,
          fills_content: true,
          doc:
            "An icon CSS class rendered in the marker. The `:marker` slot wins when both are set."
        )
      ]
    }
  end
end
