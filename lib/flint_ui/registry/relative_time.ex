defmodule FlintUI.Registry.RelativeTime do
  @moduledoc false

  alias FlintUI.Registry.Entry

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
