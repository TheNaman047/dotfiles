import { Plugin } from "@opencode/plugin/tui"
import { createMemo, Show } from "solid-js"

const compact = new Intl.NumberFormat("en", { notation: "compact", maximumFractionDigits: 1 })
const exact = new Intl.NumberFormat("en")

export default Plugin.define({
  id: "dotfiles.model-usage.tui",
  setup(ctx) {
    return ctx.ui.slot({
      append: "prompt.footer.status",
      render(props) {
        const usage = createMemo(() => {
          const model = ctx.ui.model.current()
          if (!props.sessionID || !model || props.mode !== "normal") return
          let input = 0
          let output = 0
          let read = 0
          let write = 0
          let reasoning = 0
          let cost = 0
          for (const message of ctx.data.session.message.list(props.sessionID)) {
            if (message.type !== "assistant" || !message.tokens) continue
            if (message.model.providerID !== model.providerID || message.model.id !== model.modelID) continue
            input += message.tokens.input
            output += message.tokens.output
            read += message.tokens.cache.read
            write += message.tokens.cache.write
            reasoning += message.tokens.reasoning
            cost += message.cost ?? 0
          }
          return {
            name: `${model.providerID}/${model.modelID}`,
            input: input + read + write,
            output: output + reasoning,
            read, write, reasoning, cost,
          }
        })

        ctx.keymap.layer(() => ({
          mode: "global",
          commands: [{
            id: "dotfiles.model-usage",
            title: "Show model usage",
            palette: true,
            slash: { name: "model-usage" },
            enabled: () => !!usage(),
            run() {
              const u = usage()
              if (!u) return
              return ctx.ui.dialog.alert({
                title: "Model usage · this session",
                message: [
                  u.name,
                  "",
                  `Input: ${exact.format(u.input)} tokens`,
                  `  Cache reads: ${exact.format(u.read)}`,
                  `  Cache writes: ${exact.format(u.write)}`,
                  `Output: ${exact.format(u.output)} tokens`,
                  `  Reasoning: ${exact.format(u.reasoning)}`,
                  ...(u.cost > 0 ? [`Reported cost: $${u.cost.toFixed(4)}`] : []),
                ].join("\n"),
              })
            },
          }],
        }))

        return (
          <Show when={usage()}>
            {u => (
              <text fg={ctx.theme.text.muted}>
                {`${compact.format(u().input)} in · ${compact.format(u().output)} out`}
              </text>
            )}
          </Show>
        )
      },
    })
  },
})
