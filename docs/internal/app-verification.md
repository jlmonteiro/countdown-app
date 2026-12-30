# `app` Verification Results (Task 0)

Date: 2026-12-30 · Toolchain: Blood 0.0.28 (`#43475fb3`) · OS: macOS arm64 · Spike dir: `/tmp/app-spikes/` (not committed)

## 1. `ui` dependency and `Window.run_with` — **Verified**

- **Manifest (`package.blood`):** requires `ui`, `ui.app`, and `ui.tokens` (the latter is needed for `ui.tokens.Theme.Dark`), plus `blood pkg lock`:
  ```blood
  Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] },
  Dep { name: "ui.app", source: .Blood, allow_ffi: true },
  Dep { name: "ui.tokens", source: .Blood },
  ```
- **Window & Scene open:**
  ```blood
  let win = ui.Window.open(960.0, 640.0, "Countdown", ui.tokens.Theme.Dark, ui.SurfaceMode.Standard { min_w_pt: 720.0, min_h_pt: 480.0 })
  let scene = ui.Scene.open<Msg>(128u64, 960.0, 640.0)
  ```
- **Loop (`Window.run_with`):**
  ```blood
  win.run_with(mut scene, mut st, 50u64, |s, mut v| { draw(s, mut v) }, |mut s, move m, move c| { on(mut s, move m, move c) })
  ```
  Compiles with `win.clone()` in `State` and `on` declared `needs { ui.WindowHost, std.sys.Fs, std.sys.Clock }`. `provide { ui.WindowHost, std.sys.SystemFs, std.sys.Clock.Live }` is placed at `main`. Window opens at 960×640 dark.

## 2. Clipboard from a button — **Verified**

- **Write:** `s.window.clipboard_write("cd1:test")` (`needs { ui.WindowHost }`)
- **Read:** `s.window.clipboard_read()` -> `Option<str>` (`needs { ui.WindowHost }`)
- **Result:** Clicking both buttons inside `Window.run_with` wrote `"cd1:test"` (confirmed with `pbpaste`) and read it back into state. No fallback needed for Task 5.

## 3. Recurring tick — **Verified**

- **Initial arm:** `ui.dispatch_with(mut scene, mut st, Msg.Tick, draw, on)` before `win.run_with`, or from `on`.
- **Re-arm in `on`:** `cmds.after(std.time.seconds(1i64), Msg.Tick)` with `wait_ms: 50u64` in `run_with`.
- **Result:** Ticks fired every ~1000 ms for 30+ s without starving. Headless frame time (`draw` + `win.present(..., .Paint, true)`) measured `< 2 ms/frame` (100 frames in `< 200 ms`).

## 4. Local time — **Verified**

- **Call:** `std.time.local(std.time.Timestamp { ns: std.time.wall_ns() })` (`needs { std.sys.Clock } fails { std.sys.IoError }`).
- **Result:** Compiles and returns the local `std.time.DateTime`.

## 5. Files and environment — **Verified**

- **`create_dir`:** `std.sys.Fs.create_dir(dir)` creates the directory and fails if it already exists.
- **`write_atomic`:** `std.sys.Fs.write_atomic(file, bytes.view_of())` writes atomically.
- **`read_regular_bounded`:** `std.sys.Fs.read_regular_bounded(file, max_bytes)` returns `std.bytes.Bytes`, converted via `.into_str()`.
- **Backup copy:** `std.sys.Fs.copy_file(file, bak)` copies bytes directly (no `Libc` rename needed); `.bak` can also be written via `write_atomic` if desired.
- **Test layers:** All file operations pass under both `std.r#test.TempDir` (`needs { std.sys.Env, std.sys.Fs }`) and `provide { std.sys.MemFs }`.
- **Environment:** `std.sys.Env.var_non_empty("HOME")` returns `Option<str>`.

## 6. Rendering and minimum window size — **Verified**

- **Gradient with alpha:** `ui.Gradient { from: ui.Color.from_rgb(0x000000u32, 0.35), to: ui.Color.clear(), vertical: true }` compiles and renders.
- **Overlay input blocking:** `ui.Style { overlay: true, blocks_input: true, ... }` blocks pointer clicks to nodes behind it (verified in headless `Scene.input_with` test).
- **Minimum window size:** Supported directly via `ui.SurfaceMode.Standard { min_w_pt: 720.0, min_h_pt: 480.0 }` (and `ui.Window.set_min_size`).
