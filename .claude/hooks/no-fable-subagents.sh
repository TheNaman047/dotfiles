#!/usr/bin/env bash
# PreToolUse(Agent): a Fable session launches Opus subagents instead of Fable ones.
# Other models inherit as usual, and a named non-Fable model is kept. Agent types
# outside the list may set their own model (web-fetch uses Haiku), so skip those.
exec jq -c '
  (.tool_input.model // "") as $want
  | (.tool_input.subagent_type // "general-purpose") as $type
  | select((.model // "") | test("fable"))
  | select(($want | test("^fable"))
      or ($want == "" and ($type | IN("general-purpose", "claude", "Explore", "Plan"))))
  | {hookSpecificOutput: {hookEventName: "PreToolUse",
      updatedInput: (.tool_input + {model: "opus"})}}'
