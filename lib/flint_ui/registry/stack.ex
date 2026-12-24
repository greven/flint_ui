defmodule FlintUI.Registry.Stack do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :stack,
      base: FlintUI.Base.Stack,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add stack",
      css: "styled/stack.css",
      blocks: stack_blocks(),
      tokens: [:spacing],
      slots: [],
      props: [
        Prop.new(
          name: :align,
          values: ["start", "center", "end", "stretch", "baseline"],
          default: "stretch",
          doc:
            "The cross-axis alignment of the children. `start` and `end` follow the writing direction;
            `stretch` makes the children fill the stack's inline size."
        ),
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "md",
          doc:
            "The space between children on the shared `--fl-spacing-*` scale. `0` joins them with no gap.
            In a pile it is the base distance each layer moves from the one in front."
        ),
        Prop.new(
          name: :justify,
          values: ["start", "center", "end", "between", "around", "evenly"],
          default: "start",
          doc:
            "The main-axis distribution of the children. It only has an effect when the stack is taller than its content."
        ),
        Prop.new(
          name: :pile,
          values: [true, false],
          default: false,
          doc:
            "Whether the children overlap along the depth axis as a pile. The last child is the front layer and earlier
            children recede along `direction`, narrowing by `shrink`, so append the newest item last. `gap` sets the base
            distance between layers, `limit` caps the visible layers, and `align` and `justify` no longer apply. A pile is
            a preview: hidden layers leave the accessibility tree, so render a count or another way to reach them."
        ),
        Prop.new(
          name: :limit,
          values: ["2", "3", "4", "5"],
          default: "3",
          doc: "How many layers a pile shows. Earlier children beyond the limit are hidden,
            in layout and from the accessibility tree. Only applies with `pile`."
        ),
        Prop.new(
          name: :direction,
          values: ["up", "down"],
          default: "up",
          doc: "The side earlier layers peek out on. `up` stacks them above the front layer,
            for a pile anchored to the bottom of a region; `down` stacks them below it.
            Only applies with `pile`."
        ),
        Prop.new(
          name: :shrink,
          values: ["none", "sm", "md", "lg"],
          default: "sm",
          doc:
            "How much narrower each layer becomes. `none` keeps every layer the same width,
            so the pile reads as a flat stack; `sm` and above taper the layers behind the front one.
            Only applies with `pile`."
        ),
        Prop.new(
          name: :depth,
          values: ["none", "soft", "strong"],
          default: "soft",
          doc:
            "How much each layer behind the front one recedes. `soft` darkens the layers in even steps and
            lets the front layer cast a shadow onto them; `strong` exaggerates both for image-heavy piles;
            `none` leaves the pile as pure geometry. The shading is decorative and changes neither
            the children nor the accessibility tree. Only applies with `pile`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-stack-align",
          default: "stretch",
          doc: "The cross-axis alignment; the `align` prop sets it from the scale."
        ),
        Var.new(
          name: "--fl-stack-gap",
          default: "var(--fl-spacing-md)",
          doc: "The space between children; the `gap` prop sets it from the spacing scale.
            In a pile it is also the peek distance between layers."
        ),
        Var.new(
          name: "--fl-stack-justify",
          default: "flex-start",
          doc: "The main-axis distribution; the `justify` prop sets it from the scale."
        ),
        Var.new(
          name: "--fl-stack-pile-offset",
          default: "calc(var(--fl-stack-gap) * -1)",
          doc: "The signed distance each layer moves from the front one in a pile; `direction`
            sets its sign from `gap`."
        ),
        Var.new(
          name: "--fl-stack-pile-shrink",
          default: "0.03",
          doc: "The fraction each layer narrows on the inline axis in a pile;
            the `shrink` prop sets it."
        )
      ]
    }
  end

  # The align, gap, justify, and pile-shrink scales; each literal mapping
  # keeps its first value as the template row.
  defp stack_blocks do
    [
      Block.new(
        prop: :align,
        values: ~w(start center end baseline),
        label: "align",
        rules: [
          %{
            selector: ~s([{marker}][data-align="{value}"]),
            declarations: [{"--fl-stack-align", "flex-start"}]
          }
        ],
        overrides: %{
          "center" => [{"--fl-stack-align", "center"}],
          "end" => [{"--fl-stack-align", "flex-end"}],
          "baseline" => [{"--fl-stack-align", "baseline"}]
        }
      ),
      Block.gap_scale("--fl-stack-gap", ~w(0 xs sm lg xl 2xl 3xl), label: "gap"),
      Block.new(
        prop: :justify,
        values: ~w(center end between around evenly),
        label: "justify",
        rules: [
          %{
            selector: ~s([{marker}][data-justify="{value}"]),
            declarations: [{"--fl-stack-justify", "center"}]
          }
        ],
        overrides: %{
          "end" => [{"--fl-stack-justify", "flex-end"}],
          "between" => [{"--fl-stack-justify", "space-between"}],
          "around" => [{"--fl-stack-justify", "space-around"}],
          "evenly" => [{"--fl-stack-justify", "space-evenly"}]
        }
      ),
      Block.new(
        prop: :shrink,
        values: ~w(none md lg),
        label: "shrink",
        rules: [
          %{
            selector: ~s([{marker}][data-shrink="{value}"][data-pile]),
            declarations: [{"--fl-stack-pile-shrink", "0"}]
          }
        ],
        overrides: %{
          "md" => [{"--fl-stack-pile-shrink", "0.05"}],
          "lg" => [{"--fl-stack-pile-shrink", "0.08"}]
        }
      ),
      # The pile position scale steps the translate and scale multipliers;
      # the first position uses the bare forms instead of a * 1 calc.
      Block.new(
        prop: :position,
        values: ~w(2 3 4 5),
        label: "pile",
        rules: [
          %{
            selector: ~s|[{marker}][data-pile][data-stack] > :nth-last-child({value})|,
            declarations: [
              {"translate", "0 calc(var(--fl-stack-pile-offset) * {value-1})"},
              {"scale", "calc(1 - var(--fl-stack-pile-shrink) * {value-1}) 1"}
            ]
          }
        ],
        overrides: %{
          "2" => [
            {"translate", "0 var(--fl-stack-pile-offset)"},
            {"scale", "calc(1 - var(--fl-stack-pile-shrink)) 1"}
          ]
        }
      ),
      # The depth scale shades each position per depth; the template row is
      # soft and strong overrides each position. The `none` rule stays
      # hand-written below the marker.
      Block.new(
        prop: :depth,
        values: ~w(soft strong),
        label: "depth",
        rules: [
          %{
            selector: ~s|[{marker}][data-depth="{value}"][data-pile] > :nth-last-child(2)|,
            declarations: [{"filter", "brightness(0.96)"}],
            overrides: %{"strong" => [{"filter", "brightness(0.94)"}]}
          },
          %{
            selector: ~s|[{marker}][data-depth="{value}"][data-pile] > :nth-last-child(3)|,
            declarations: [{"filter", "brightness(0.93)"}],
            overrides: %{"strong" => [{"filter", "brightness(0.88)"}]}
          },
          %{
            selector: ~s|[{marker}][data-depth="{value}"][data-pile] > :nth-last-child(4)|,
            declarations: [{"filter", "brightness(0.9)"}],
            overrides: %{"strong" => [{"filter", "brightness(0.82)"}]}
          },
          %{
            selector: ~s|[{marker}][data-depth="{value}"][data-pile] > :nth-last-child(5)|,
            declarations: [{"filter", "brightness(0.87)"}],
            overrides: %{"strong" => [{"filter", "brightness(0.76)"}]}
          }
        ]
      ),
      # The limit scale clamps the pile with arithmetic on the limit value;
      # the first step uses the bare offset instead of a * 1 calc.
      Block.new(
        prop: :limit,
        values: ~w(2 3 4 5),
        label: "limit",
        rules: [
          %{
            selector: ~s([{marker}][data-limit="{value}"][data-pile]),
            declarations: [
              {"padding-block",
               "max(0px, calc(var(--fl-stack-pile-offset) * -{value-1})) max(0px, calc(var(--fl-stack-pile-offset) * {value-1}))"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-limit="{value}"][data-pile] > :nth-last-child(n + {value+1})|,
            declarations: [{"display", "none"}]
          }
        ],
        overrides: %{
          "2" => [
            {"padding-block",
             "max(0px, calc(var(--fl-stack-pile-offset) * -1)) max(0px, var(--fl-stack-pile-offset))"}
          ]
        }
      )
    ]
  end
end
