# Screen ruler

A screen ruler for Serpantinum. Freezes the focused screen, snaps to edges and copies sizes.

## Use

In the screenshot tool, select any area, press **…** and then the ruler button, next to QR, text and colour. The screenshot tool closes and the ruler opens on the whole screen. The selection itself is not measured.

Or bind a key to:

```sh
serpantinum plugin ipc goutham.ruler toggle
```

| Action | Result |
| --- | --- |
| Move | Width and height of the area under the pointer |
| Drag | Box that snaps to what it surrounds |
| Ctrl + drag | Box kept exactly as dragged |
| Click, Enter, Space | Copy `WxH` |
| Arrows, Shift + arrows | Move the pointer 1 or 10 screen pixels. With a held box, change its width or height |
| Ctrl + arrows, Ctrl + Shift + arrows | Move a held box 1 or 10 screen pixels |
| Backspace | Release a held box |
| Tab | Edge tolerance |
| U | Layout or screen pixels |
| H | Show or hide keys on the measuring screen |
| Esc, right click | Close |

The same list is in Settings → Plugins → Screen ruler.

## Permissions

- `exec`: runs `grim` to capture the focused screen and `rm` to delete that capture.
- `clipboard`: copies the measured size.
