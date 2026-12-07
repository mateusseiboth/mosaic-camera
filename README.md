# mosaic-camera

The Camera app of **Mosaic**, a Linux phone shell with the look of Windows Phone 8.1 / 10 Mobile: full-screen viewfinder with the phone camera's side column on the right edge, camera roll one swipe away.

| Viewfinder | Recording | Settings | Camera roll |
|---|---|---|---|
| ![](docs/screenshots/viewfinder.png) | ![](docs/screenshots/recording.png) | ![](docs/screenshots/settings.png) | ![](docs/screenshots/roll.png) |

(Screenshots in demo mode, `MOSAIC_CAMERA_DEMO=1`.)

## What it does

- Side column: "…" settings, switch camera, flash (off / auto / on), photo or video, the big shutter, and the last photo, which opens the camera roll.
- Tap the picture to focus (corner-bracket focus square); white flash when a photo is taken.
- Self-timer (2 / 5 / 10 s) with a big countdown, rule-of-thirds grid, 16:9 or 4:3.
- Video with a blinking red dot and running time.
- Camera roll: swipe left from the viewfinder (or tap the thumbnail); photos newest first, one per screen, delete from the app bar.
- Volume up or a camera key also takes the picture. Back closes settings or the roll, then quits.
- Photos go to `~/Pictures/Camera`, videos to `~/Videos/Camera` (XDG user dirs), named `WP_yyyyMMdd_HH_mm_ss`.

## Camera backends

The app uses QtMultimedia (`Camera` + `CaptureSession`, FFmpeg backend). It picks at start:

1. **libcamera phones** (e.g. the Xiaomi 11 Lite 5G NE, whose sensors only work through libcamera's soft ISP): if `libcamerify` is installed, the app re-runs itself under it. libcamerify is libcamera's V4L2 compatibility layer (an `LD_PRELOAD` wrapper), so QtMultimedia sees the libcamera cameras as V4L2 devices. Set `MOSAIC_CAMERA_NO_LIBCAMERIFY=1` to skip it.
2. **Plain V4L2 cameras** (USB webcams, phones with V4L2 drivers): QtMultimedia directly.
3. **Demo** (`MOSAIC_CAMERA_DEMO=1`): a generated scene stands in for the camera so the UI can be developed and screenshotted on a desktop without one; photos are saved from it, video is only simulated.

If no camera is found, the viewfinder says so.

Packages on Arch Linux ARM: `qt6-multimedia qt6-multimedia-ffmpeg libcamera` (check that `libcamerify` is there: `pacman -Ql libcamera | grep libcamerify`; otherwise `libcamera-tools`). A GStreamer path (`libcamerasrc` through `gst-plugin-libcamera` with Qt's GStreamer backend) is a possible alternative if libcamerify doesn't work on a device; it's not implemented yet.

Part of Mosaic — see [mosaic-shell](https://github.com/mateusseiboth/mosaic-shell) and [mosaic-controls](https://github.com/mateusseiboth/mosaic-controls).

## Building

Needs Rust, Qt 6 (Base, Declarative, Multimedia) and [mosaic-controls](https://github.com/mateusseiboth/mosaic-controls) next to this repository:

```sh
git clone https://github.com/mateusseiboth/mosaic-controls
git clone https://github.com/mateusseiboth/mosaic-camera
cd mosaic-camera
MOSAIC_CAMERA_DEMO=1 cargo run   # without a camera
cargo run                        # with one
```

Install `target/release/mosaic-camera` in `PATH` and `dist/org.mosaic.Camera.desktop` in `/usr/share/applications`.

## Not affiliated with Microsoft

Independent project inspired by the Windows Phone design; not affiliated with or endorsed by Microsoft. Windows Phone is a trademark of Microsoft Corporation. No Microsoft code, fonts, icons or sounds are included.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
