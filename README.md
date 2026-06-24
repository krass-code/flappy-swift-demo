# flappy-swift-demo

A Flappy-Bird-style game running on the XIAO ESP32-C6, written in Embedded Swift. You roll the board to fly the bird through gaps in scrolling obstacles. The whole thing — the SSD1315 OLED driver, the LSM6DS3 accelerometer reads, and the game itself — is a few hundred lines of Swift with no heap allocation.

📺 **Featured in:** [Embedded Swift on the XIAO ESP32-C6 (YouTube)](https://youtu.be/_YwwTJ3TDpE) — built on the same foundation as [tilt-oled-swift](https://github.com/krass-code/tilt-oled-swift).

## What it is

- 64×128 monochrome OLED renders a flappy-bird-style game.
- 24×24 Swift bird sprite at a fixed X column near the USB-C end.
- Vertical obstacle bars scroll right-to-left with random gaps.
- Direct tilt control: roll the board left/right to move the bird up/down.
- Crash → blank screen.
- XIAO user button (GPIO 9) restarts after game over.

## Hardware

- [XIAO ESP32-C6](https://www.seeedstudio.com/Seeed-Studio-XIAO-ESP32C6-p-5884.html) (Seeed Studio).
- [Grove Base for XIAO](https://www.seeedstudio.com/Grove-Shield-for-Seeeduino-XIAO-p-4621.html).
- [Grove OLED Display 0.96" (SSD1315)](https://www.seeedstudio.com/Grove-OLED-Display-0-96-SSD1315-p-4294.html) on I²C.
- [Grove 6-Axis Accelerometer & Gyroscope (LSM6DS3)](https://www.seeedstudio.com/Grove-6-Axis-Accelerometer-Gyroscope.html) on I²C.
- I²C pins: SDA = GPIO 22, SCL = GPIO 23.
- OLED address: 0x3C. Accelerometer address: 0x6A.

## How to build

From a fresh shell, in the project root:

```
source env.sh
idf.py set-target esp32c6
idf.py menuconfig
```

In menuconfig, search for `ESP_CONSOLE` and set "Channel for console output" → "USB Serial/JTAG Controller". (Required once per project for USB-CDC `print()` to reach the monitor.)

Then build, flash, monitor:

```
idf.py -p /dev/cu.usbmodem14401 flash monitor
```

The `-p` port will differ on your machine; run `ls /dev/cu.usbmodem*` to find it.

## File structure

```
flappy-swift-demo/
├── env.sh                       # source this in every shell
├── CMakeLists.txt
├── README.md
└── main/
    ├── CMakeLists.txt
    ├── BridgingHeader.h         # ESP-IDF C headers for Swift
    ├── idf_component.yml        # depends on espressif/idf_swift
    ├── Main.swift               # game loop: read sensor, update, render
    ├── I2CBus.swift             # I2CBus + I2CDevice — generic I²C wrappers
    ├── SSD1315.swift            # OLED API: fill, setPixel, drawDot, drawRect, blit, present
    ├── SSD1315+Init.swift       # ~25-byte magic-number init sequence
    ├── SwiftLogoSmall.swift     # 24×24 Swift bird sprite
    ├── LSM6DS3.swift            # accelerometer wrapper: init + read()
    ├── Button.swift             # XIAO user button on GPIO 9
    └── FlappyGame.swift         # game state, update, collision, rendering
```

## Controls

- **Roll the board left/right**: bird moves up/down (X axis tilt).
- **Hit an obstacle**: screen blanks.
- **Press the XIAO user button**: restart the game.

## Tuning knobs (all at top of `FlappyGame.swift`)

- `birdX`: bird's fixed horizontal position. Currently 16.
- `obstacleWidth`: thickness of obstacle bars. Currently 4.
- `obstacleScrollSpeed`: pixels per tick. Currently 1.5.
- `obstacleSpawnInterval`: ticks between spawns. Currently 60 (~2 sec at 30 FPS).
- `tiltSensitivity`: how much tilt maps to vertical range. Currently 1.0 (full ±1G = full screen height).

## Known limitations / shortcuts

- **Bird Y snaps to multiples of 8.** The SSD1315 framebuffer is page-organised (8 vertical pixels per byte), and our `blit` only works at page boundaries. Snapping the bird to page-aligned Y avoids visual wrap-around bugs. Movement is stepped, not smooth.
- **No game-over text rendering.** Crash blanks the screen; press the button to restart.
- **Direct tilt control, not physics.** An earlier iteration had Flappy-Bird-style gravity + a button-flap; I switched to direct position control because tilt physics was too hard to play. Trade-off: less authentic Flappy Bird feel; gain: actually playable on a board you're holding in your hand.
- **OLED orientation flipped via `0xA0`** in the init sequence so the bird appears near the USB-C end of the board.
- **X axis used for control**, not Y. The LSM6DS3 on the Grove module is oriented such that Y reads ~+1.0 G at rest (gravity along Y); X reads ~0 at rest. Using X means the bird sits at vertical centre on boot.

## License

MIT — see [LICENSE](LICENSE).
