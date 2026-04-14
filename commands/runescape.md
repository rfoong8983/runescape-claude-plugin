---
description: "Toggle RuneScape text effects — flash, glow, wave, and scroll color cycling"
argument-hint: "[on|off|flash1|flash2|flash3|glow1|glow2|glow3|wave|wave2|scroll|random|rotate|bg]"
---

RuneScape text effect controller. Based on the argument, take ONE of these actions:

**No argument or "on":** Start the daemon in the background:
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" &`
- Tell the user: "Buying gf 10k ~~ RuneScape mode activated! Use /runescape off to stop."

**"off":** Stop the daemon:
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" stop`
- Tell the user: "RuneScape mode deactivated. Your terminal has been restored to its boring default colors."

**"bg":** Toggle background color cycling:
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" config bg`
- Tell the user: "Background color cycling toggled."

**"random":** Switch to random mode:
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" config random`
- Tell the user: "Switched to random mode — chaos reigns."

**"rotate":** Switch to rotating mode:
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" config rotate`
- Tell the user: "Switched to rotating mode — cycling through all effects."

**An effect name (flash1, flash2, flash3, glow1, glow2, glow3, wave, wave2, scroll):**
- Run: `ruby "${CLAUDE_PLUGIN_ROOT}/scripts/runescape-daemon.rb" config <effect>`
- Tell the user which effect was set.

**Anything else:** List available commands and effects.
