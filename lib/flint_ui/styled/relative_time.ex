defmodule FlintUI.Styled.RelativeTime do
  @moduledoc false

  alias FlintUI.Styled.Entry

  def entry do
    %Entry{
      name: :relative_time,
      base: FlintUI.Base.RelativeTime,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add relative_time",
      css: "styled/relative_time.css",
      props: []
    }
  end
end
