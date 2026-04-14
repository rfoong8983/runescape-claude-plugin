# RuneScape Text Plugin — Design

## How It Works

A background Ruby daemon continuously writes iTerm2 proprietary escape sequences to cycle the terminal's default foreground color. Since iTerm2 retroactively applies the default foreground color to all un-styled text, everything on screen — user input and Claude output — flashes/glows/waves together.

**iTerm2 escape sequences used:**
- `\033]10;rgb:RR/GG/BB\007` — set default foreground color
- `\033]11;rgb:RR/GG/BB\007` — set default background color (optional)

## Effects

| Effect | Behavior |
|--------|----------|
| `flash1` | Alternates red <-> yellow (100ms) |
| `flash2` | Alternates cyan <-> blue (100ms) |
| `flash3` | Alternates green <-> magenta (100ms) |
| `glow1` | Smooth cycle through red -> orange -> yellow -> red (warm spectrum) |
| `glow2` | Smooth cycle through cyan -> blue -> purple -> cyan (cool spectrum) |
| `glow3` | Full rainbow HSL sweep |
| `wave` | Sinusoidal hue oscillation (smooth back-and-forth) |
| `wave2` | Faster sinusoidal oscillation with wider hue range |
| `scroll` | Hue rotates in one direction at varying speed (accelerate/decelerate) |

## Modes

- **Random** — Every 5 seconds, randomly picks a new effect
- **Configurable** — Locks to a single chosen effect
- **Rotating** — Cycles through all effects in order, 10 seconds each

## Commands

- `/runescape` or `/runescape on` — Start the daemon (default: random mode)
- `/runescape off` — Stop the daemon, restore original colors
- `/runescape <effect>` — Set configurable mode with specific effect (e.g., `/runescape flash1`)
- `/runescape random` — Switch to random mode
- `/runescape rotate` — Switch to rotating mode
- `/runescape bg` — Toggle background color cycling on/off

## Plugin Structure

```
runescape-text/
├── .claude-plugin/
│   └── plugin.json
├── scripts/
│   └── runescape-daemon.rb     # Background color cycling daemon
├── commands/
│   └── runescape.md            # /runescape command definition
└── hooks/
    └── hooks.json              # SessionStart hook to auto-launch
```

## Daemon Lifecycle

- **PID file** at `/tmp/runescape-daemon.pid` for process management
- **Config file** at `/tmp/runescape-daemon.conf` — daemon watches this for mode/effect changes (simple file-based IPC, no sockets)
- **SessionStart hook** auto-launches the daemon when Claude Code starts
- **On stop** — restores original foreground/background via iTerm2 reset sequences
- **Graceful cleanup** — traps SIGTERM/SIGINT to restore colors before exit

## Background Color

When enabled, the background shifts subtly (low saturation, low brightness) to complement the foreground effect without making text unreadable. Think dark purple -> dark blue -> dark teal, not bright flashing.
