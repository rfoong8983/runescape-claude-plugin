#!/usr/bin/env ruby
# frozen_string_literal: true

# RuneScape Text Effects Daemon
# Cycles iTerm2 terminal colors using proprietary escape sequences.
#
# Usage:
#   ruby runescape-daemon.rb          # Start daemon
#   ruby runescape-daemon.rb stop     # Stop daemon
#   ruby runescape-daemon.rb config <option>  # Change settings
#
# iTerm2 sequences:
#   \033]10;rgb:RR/GG/BB\007  — set default foreground
#   \033]11;rgb:RR/GG/BB\007  — set default background

PID_FILE = "/tmp/runescape-daemon.pid"
CONFIG_FILE = "/tmp/runescape-daemon.conf"
FRAME_DELAY = 0.05 # 50ms per frame — smooth enough for color cycling

# --- Color math ---

def hsl_to_rgb(h, s, l)
  h = h % 360.0
  s = s.clamp(0.0, 1.0)
  l = l.clamp(0.0, 1.0)

  c = (1.0 - (2.0 * l - 1.0).abs) * s
  x = c * (1.0 - ((h / 60.0) % 2 - 1.0).abs)
  m = l - c / 2.0

  r1, g1, b1 = case (h / 60.0).floor % 6
                when 0 then [c, x, 0]
                when 1 then [x, c, 0]
                when 2 then [0, c, x]
                when 3 then [0, x, c]
                when 4 then [x, 0, c]
                when 5 then [c, 0, x]
                end

  [(r1 + m), (g1 + m), (b1 + m)]
end

def rgb_hex(r, g, b)
  "%02x/%02x/%02x" % [(r * 255).round, (g * 255).round, (b * 255).round]
end

def set_fg(r, g, b)
  print "\033]10;rgb:#{rgb_hex(r, g, b)}\007"
end

def set_bg(r, g, b)
  print "\033]11;rgb:#{rgb_hex(r, g, b)}\007"
end

def reset_colors
  print "\033]10;\007"  # reset fg to profile default
  print "\033]11;\007"  # reset bg to profile default
end

# --- Effects ---

EFFECTS = %w[flash1 flash2 flash3 glow1 glow2 glow3 wave wave2 scroll].freeze

def effect_flash(tick, color_a, color_b)
  (tick / 2) % 2 == 0 ? color_a : color_b
end

def apply_effect(effect, tick)
  case effect
  when "flash1"
    # red <-> yellow
    effect_flash(tick, [1.0, 0.0, 0.0], [1.0, 1.0, 0.0])
  when "flash2"
    # cyan <-> blue
    effect_flash(tick, [0.0, 1.0, 1.0], [0.2, 0.2, 1.0])
  when "flash3"
    # green <-> magenta
    effect_flash(tick, [0.0, 1.0, 0.0], [1.0, 0.0, 1.0])
  when "glow1"
    # warm: red -> orange -> yellow -> red (hue 0-60)
    hue = (tick * 3) % 60
    hsl_to_rgb(hue, 1.0, 0.5)
  when "glow2"
    # cool: cyan -> blue -> purple -> cyan (hue 180-300)
    hue = 180 + (tick * 3) % 120
    hsl_to_rgb(hue, 1.0, 0.5)
  when "glow3"
    # full rainbow
    hue = (tick * 4) % 360
    hsl_to_rgb(hue, 1.0, 0.5)
  when "wave"
    # sinusoidal hue oscillation (slow)
    hue = 180 + Math.sin(tick * 0.05) * 180
    hsl_to_rgb(hue, 1.0, 0.5)
  when "wave2"
    # faster sine, wider range
    hue = 180 + Math.sin(tick * 0.12) * 180
    hsl_to_rgb(hue, 1.0, 0.55)
  when "scroll"
    # continuous rotation with speed variation
    speed = 2 + Math.sin(tick * 0.03) * 1.5
    hue = (tick * speed) % 360
    hsl_to_rgb(hue, 1.0, 0.5)
  else
    hsl_to_rgb((tick * 4) % 360, 1.0, 0.5) # fallback: rainbow
  end
end

def bg_color_for(tick)
  # subtle dark shifting background
  hue = (tick * 1.5) % 360
  hsl_to_rgb(hue, 0.4, 0.08)
end

# --- Config ---

def read_config
  return { mode: "random", effect: EFFECTS.sample, bg: false } unless File.exist?(CONFIG_FILE)

  lines = File.read(CONFIG_FILE).lines.map(&:strip)
  config = {}
  lines.each do |line|
    key, value = line.split("=", 2)
    config[key.strip] = value&.strip if key
  end

  {
    mode: config["mode"] || "random",
    effect: config["effect"] || EFFECTS.sample,
    bg: config["bg"] == "on"
  }
rescue StandardError
  { mode: "random", effect: EFFECTS.sample, bg: false }
end

def write_config(mode:, effect:, bg:)
  File.write(CONFIG_FILE, "mode=#{mode}\neffect=#{effect}\nbg=#{bg ? 'on' : 'off'}\n")
end

# --- Process management ---

def write_pid
  File.write(PID_FILE, Process.pid.to_s)
end

def cleanup
  reset_colors
  File.delete(PID_FILE) if File.exist?(PID_FILE)
  File.delete(CONFIG_FILE) if File.exist?(CONFIG_FILE)
end

def already_running?
  return false unless File.exist?(PID_FILE)

  pid = File.read(PID_FILE).strip.to_i
  Process.kill(0, pid)
  true
rescue Errno::ESRCH, Errno::EPERM
  File.delete(PID_FILE)
  false
end

# --- Main ---

def run
  if ARGV[0] == "stop"
    if File.exist?(PID_FILE)
      pid = File.read(PID_FILE).strip.to_i
      Process.kill("TERM", pid)
      puts "RuneScape daemon stopped."
    else
      puts "No daemon running."
    end
    return
  end

  if ARGV[0] == "config"
    # Update config without restarting
    config = read_config
    case ARGV[1]
    when "random"
      write_config(mode: "random", effect: config[:effect], bg: config[:bg])
    when "rotate"
      write_config(mode: "rotate", effect: config[:effect], bg: config[:bg])
    when "bg"
      write_config(mode: config[:mode], effect: config[:effect], bg: !config[:bg])
    when *EFFECTS
      write_config(mode: "fixed", effect: ARGV[1], bg: config[:bg])
    end
    return
  end

  if already_running?
    puts "RuneScape daemon already running."
    return
  end

  $stdout.sync = true
  write_pid

  trap("INT") { cleanup; exit }
  trap("TERM") { cleanup; exit }

  # Write initial config if none exists
  write_config(mode: "random", effect: EFFECTS.sample, bg: false) unless File.exist?(CONFIG_FILE)

  tick = 0
  current_effect = nil
  effect_start_tick = 0
  last_config_check = Time.now
  config = nil

  loop do
    # Re-read config every ~0.5s (every 10 frames)
    if config.nil? || Time.now - last_config_check > 0.5
      config = read_config
      last_config_check = Time.now

      case config[:mode]
      when "random"
        # Switch effect every ~5 seconds (100 ticks)
        if current_effect.nil? || (tick - effect_start_tick) > 100
          current_effect = EFFECTS.sample
          effect_start_tick = tick
        end
      when "rotate"
        # Cycle effects every ~10 seconds (200 ticks)
        idx = ((tick / 200) % EFFECTS.length).floor
        current_effect = EFFECTS[idx]
      when "fixed"
        current_effect = config[:effect]
      end

      # Background
      if config[:bg]
        r, g, b = bg_color_for(tick)
        set_bg(r, g, b)
      end
    end

    current_effect ||= EFFECTS.sample

    r, g, b = apply_effect(current_effect, tick)
    set_fg(r, g, b)

    tick += 1
    sleep FRAME_DELAY
  end
end

run
