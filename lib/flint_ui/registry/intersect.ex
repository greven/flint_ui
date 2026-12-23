defmodule FlintUI.Registry.Intersect do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :intersect,
      base: FlintUI.Base.Intersect,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add intersect",
      css: "styled/intersect.css",
      props: []
    }
  end
end
