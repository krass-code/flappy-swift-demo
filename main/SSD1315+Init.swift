// SSD1315 power-on command sequence. ~25 bytes of register writes that
// configure the controller for 128x64 monochrome operation. Sourced from
// the SSD1315 datasheet (Solomon Systech) and the canonical SSD1306/1315
// initialization recipes used across the maker community. There is no
// Swift insight here — the same magic numbers appear in every C driver.
//
// Hidden in a separate file so the main wrapper code stays readable.

extension SSD1315 {
  static let initSequence: [UInt8] = [
    0x00,        // Co=0, D/C=0 — everything that follows is a command.

    0xAE,        // Display OFF.

    0xD5, 0x80,  // Set display clock divide ratio / oscillator frequency.

    0xA8, 0x3F,  // Set multiplex ratio = 63 (for 64-row panel).

    0xD3, 0x00,  // Set display offset = 0.

    0x40,        // Set display start line = 0.

    0x8D, 0x14,  // Enable internal charge pump.

    0x20, 0x00,  // Set memory addressing mode = horizontal.

    0xA0,        // Segment remap normal (column 0 mapped to SEG0).
                 // Was 0xA1; flipped 2026-05-27 so bird-at-X=16 appears
                 // near the USB-C end of the board.
    0xC8,        // COM output scan direction = remapped (top to bottom).

    0xDA, 0x12,  // COM pins hardware configuration (alternative, no remap).

    0x81, 0xFF,  // Set contrast control — maxed for on-camera readability.

    0xD9, 0xF1,  // Set pre-charge period.

    0xDB, 0x40,  // Set VCOMH deselect level.

    0xA4,        // Resume display from RAM content (not all-pixels-on).
    0xA6,        // Set display mode to normal (not inverted).

    0xAF,        // Display ON.
  ]
}
