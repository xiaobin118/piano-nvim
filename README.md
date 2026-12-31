# piano-nvim

将 [defaultxr/piano-mode](https://github.com/defaultxr/piano-mode) 的键盘钢琴模式移植到 Neovim（0.11+）。支持 Windows MIDI 和 SuperCollider。声音后端需要 LuaJIT，默认的 `diagnostic` 模式只显示音符编号。

## 安装

使用 lazy.nvim，在插件列表中加入以下配置。

```lua
{
  "xiaobin118/piano-nvim",
  main = "piano",
  cmd = { "PianoToggle", "PianoOctave", "PianoPanic" },
  opts = { backend = "winmm" }, -- Windows 系统 MIDI，其他平台请参见下方配置
}
```

运行 `:PianoToggle`，按 `z` 弹奏中央 C（60）。按 Esc、Enter 或 Ctrl-G 退出。切换缓冲区也会退出并恢复原来的局部映射。

| 操作 | 效果 |
| --- | --- |
| `z s x d c v g b h n j m , l . ; /` | 从 C4 开始，每键升一个半音 |
| `q 2 w 3 e r 5 t 6 y 7 u i 9 o 0 p [ = ]` | 从 C5 开始，每键升一个半音 |
| Alt+[ / Alt+] | 降低 / 升高一个八度 |
| `:PianoOctave 4` | 设置起始八度，范围 0 到 8 |
| F1 到 F9 | 选择八度 0 到 8，需开启 fn_octaves |
| `:PianoPanic` | 紧急停音 |

## 声音后端

以下示例任选其一。使用 lazy.nvim 时，将配置表放在上面的 `opts` 中即可。

### Windows MIDI

使用系统默认 MIDI 输出设备的第 1 通道。若系统提供 Microsoft GS Wavetable Synth，可直接使用钢琴音色。若默认设备是外部 MIDI 接口，声音由连接的设备产生。

```lua
require("piano").setup({
  backend = "winmm",
  winmm = {
    device = -1,   -- 系统默认，指定设备时从 0 开始
    program = 0,   -- General MIDI 钢琴，范围 0–127
    velocity = 80, -- 力度 1–127
  },
})
```

紧急停音会向第 1 通道发送 All Sound Off，共用该通道的其他音符也会停止。

### SuperCollider

在 SuperCollider IDE 中执行 `s.boot;`，等待服务器就绪。插件通过 UDP 直接发送 [OSC 命令](https://doc.sccode.org/Reference/Server-Command-Reference.html)，无需 Common Lisp。

```lua
require("piano").setup({
  backend = "supercollider",
  supercollider = {
    host = "127.0.0.1", -- IPv4
    port = 57110,
    instrument = "default",
    amp = 0.1, -- 0–1
  },
})
```

自定义 SynthDef 需已加载，接受 `freq`、`amp`，并在 `gate` 变为 0 后释放节点。紧急停音只释放插件正在控制的节点。UDP 发送成功无法确认服务器已收到消息。如果没有声音，在 IDE 执行 `s.addr.postln;` 核对地址和端口，并检查 Post 窗口中的错误。

## 配置

使用自定义回调时选择 `diagnostic`。另外两个后端自行处理按键和释放。每次调用 `setup` 都会退出钢琴模式并重置未指定的选项。

```lua
require("piano").setup({
  backend = "diagnostic",
  octave = 4,
  release_ms = 190,
  fn_octaves = false,
  -- layout = { a = 0, w = 1, s = 2 }, -- 替换整套键位，数字表示半音偏移
  on_press = function(note) print("Note on", note) end,
  on_release = function(note) print("Note off", note) end,
})
```

与原版一样，同一时间只有一个音符。换音时先释放旧音。终端通常不提供松键事件，因此重复按键会延长当前音符，停止输入后自动释放。如果长按时声音中断，可将 `release_ms` 调高到略大于系统首次按键重复延迟。超出 MIDI 范围的音符会被忽略。

## 测试

在仓库根目录运行 `nvim --headless -u NONE -i NONE -n -l tests/run.lua`。

## 许可

基于 modula t. 的 piano-mode（Copyright © 2016–2021 modula t.），按 [GPL-3.0-or-later](LICENSE) 发布。
