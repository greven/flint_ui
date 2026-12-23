defmodule FlintUI.Registry.Date do
  @moduledoc false

  alias FlintUI.Registry.Entry

  def entry do
    %Entry{
      name: :date,
      base: FlintUI.Base.Date,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add date",
      css: "styled/date.css",
      related: [:number, :relative_time],
      props: []
    }
  end
end
