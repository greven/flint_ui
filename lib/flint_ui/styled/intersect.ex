defmodule FlintUI.Styled.Intersect do
  @moduledoc false

  alias FlintUI.Styled.Entry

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
