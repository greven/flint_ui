defmodule FlintUI.Registry.MenuMark do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Var}

  def entry do
    %Entry{
      name: :menu_mark,
      base: FlintUI.Base.MenuMark,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add menu_mark",
      css: "styled/menu_mark.css",
      tokens: [:color, :control, :duration, :ease],
      props: [],
      vars: [
        Var.new(
          name: "--fl-menu-mark-size",
          default: "var(--fl-control-icon-md)",
          doc: "The mark's inline size. The height follows the 16:12 grid ratio."
        )
      ]
    }
  end
end
