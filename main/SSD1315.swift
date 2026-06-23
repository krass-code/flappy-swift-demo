// A Swift wrapper around the SSD1315 OLED controller over I²C.
// 128x64 monochrome display, addressable as a framebuffer of 1024 bytes
// (8 pages of 128 columns; each byte holds 8 vertical pixels of one page).

struct SSD1315 {
  static let width = 128
  static let height = 64
  static let pages = height / 8                 // 8 pages
  static let bufferSize = width * pages         // 1024 bytes

  let device: I2CDevice

  // Embedded Swift has no heap — every allocation is fixed at compile time.
  // The framebuffer lives as a stored property on the struct.
  var framebuffer: (
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
    UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64
  ) = (
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0
  )

  init(bus: I2CBus, address: UInt16 = 0x3C) {
    self.device = I2CDevice(bus: bus, address: address)

    // Send the SSD1315 power-on command sequence.
    Self.initSequence.withUnsafeBufferPointer { buf in
      device.write(buf.baseAddress!, count: buf.count)
    }
  }

  // Fill the framebuffer with a solid value (0x00 = all off, 0xFF = all on).
  mutating func fill(_ value: UInt8) {
    let pattern: UInt64 = UInt64(value) &* 0x0101010101010101
    withUnsafeMutableBytes(of: &framebuffer) { raw in
      let words = raw.bindMemory(to: UInt64.self)
      for i in 0..<words.count {
        words[i] = pattern
      }
    }
  }

  // Set a single pixel. (0,0) is top-left; (127, 63) is bottom-right.
  mutating func setPixel(x: Int, y: Int, on: Bool) {
    if x < 0 || x >= Self.width { return }
    if y < 0 || y >= Self.height { return }
    let page = y / 8
    let bit: UInt8 = 1 << (y % 8)
    let idx = page * Self.width + x
    withUnsafeMutableBytes(of: &framebuffer) { fb in
      if on {
        fb[idx] |= bit
      } else {
        fb[idx] &= ~bit
      }
    }
  }

  // Draw a filled square `size` pixels wide centred at (cx, cy).
  // Use small odd sizes for a clean centred look (3, 5, 7).
  mutating func drawDot(centreX cx: Int, centreY cy: Int, size: Int = 5) {
    let half = size / 2
    for dy in -half...half {
      for dx in -half...half {
        setPixel(x: cx + dx, y: cy + dy, on: true)
      }
    }
  }

  // Draw a filled rectangle from (x, y) of given width × height.
  mutating func drawRect(x: Int, y: Int, width w: Int, height h: Int) {
    for dy in 0..<h {
      for dx in 0..<w {
        setPixel(x: x + dx, y: y + dy, on: true)
      }
    }
  }

  // Copy a monochrome bitmap into the framebuffer at (x, y).
  // The bitmap is in SSD1306 vertical-page format: each byte is 8 vertical
  // pixels of one column in one page. Width must be in pixels, height must
  // be a multiple of 8.
  mutating func blit(
    bitmap: UnsafePointer<UInt8>,
    atX x: Int, atY y: Int,
    width w: Int, height h: Int
  ) {
    let pagesHigh = h / 8
    let startPage = y / 8

    withUnsafeMutableBytes(of: &framebuffer) { fb in
      for page in 0..<pagesHigh {
        let fbPage = startPage + page
        if fbPage < 0 || fbPage >= Self.pages { continue }
        for col in 0..<w {
          let fbCol = x + col
          if fbCol < 0 || fbCol >= Self.width { continue }
          let fbIdx = fbPage * Self.width + fbCol
          let bmpIdx = page * w + col
          fb[fbIdx] = bitmap[bmpIdx]
        }
      }
    }
  }

  // Push the framebuffer to the display.
  // The 0x40 prefix tells the controller "data, not commands."
  mutating func present() {
    // First: explicitly tell the panel which column and page window we're
    // about to write. Some SSD1315 panels (the Grove one) have an offset
    // that left/right-shifts the output when these aren't set — the bird
    // wraps around the right edge without this.
    let windowCmds: [UInt8] = [
      0x00,             // Co=0, D/C=0: commands follow.
      0x21, 0, 127,     // Set column address: start=0, end=127.
      0x22, 0, 7,       // Set page address: start=0, end=7.
    ]
    windowCmds.withUnsafeBufferPointer { buf in
      device.write(buf.baseAddress!, count: buf.count)
    }

    withUnsafeMutableBytes(of: &framebuffer) { fb in
      // We need a single transmission of [0x40] + framebuffer bytes.
      // Build it in a stack-allocated buffer (no heap).
      var packet: (UInt8, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64,
                   UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64) = (
        0x40,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0,  0, 0, 0, 0, 0, 0, 0, 0
      )

      withUnsafeMutableBytes(of: &packet) { pkt in
        // Copy the framebuffer in after the 0x40 prefix.
        for i in 0..<Self.bufferSize {
          pkt[i + 1] = fb[i]
        }
        device.write(
          pkt.baseAddress!.assumingMemoryBound(to: UInt8.self),
          count: Self.bufferSize + 1
        )
      }
    }
  }
}
