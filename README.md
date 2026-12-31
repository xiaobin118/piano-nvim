# piano-nvim

将 [defaultxr/piano-mode](https://github.com/defaultxr/piano-mode) 的键盘钢琴模式移植到 Neovim（0.11+）。在普通模式下用电脑键盘发送 MIDI 音符编号。默认只显示按下和释放的编号，**不会直接发声**。要听到声音，请将两个回调连接到合成器或 MIDI 输出。

## 安装

使用 lazy.nvim，在插件列表中加入以下配置。

```lua
{
  "xiaobin118/piano-nvim",
  main = "piano",
  cmd = { "PianoToggle", "PianoOctave", "PianoPanic" },
  opts = {},
}
```

运行 `:PianoToggle`，按 `z` 会显示 60（中央 C）。按 Esc、Enter 或 Ctrl-G 退出。切换缓冲区也会退出并恢复原来的局部映射。

| 操作 | 效果 |
| --- | --- |
| `z s x d c v g b h n j m , l . ; /` | 从 C4 开始，每键升一个半音 |
| `q 2 w 3 e r 5 t 6 y 7 u i 9 o 0 p [ = ]` | 从 C5 开始，每键升一个半音 |
| Alt+[ / Alt+] | 降低 / 升高一个八度 |
| `:PianoOctave 4` | 设置起始八度，范围 0 到 8 |
| F1 到 F9 | 选择八度 0 到 8，需开启 fn_octaves |
| `:PianoPanic` | 对 0 到 127 的所有音符发送释放事件 |

## 配置

使用 lazy.nvim 时可把下表填入 `opts`。手动加载时调用以下函数。

```lua
require("piano").setup({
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
