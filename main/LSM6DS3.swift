// A Swift wrapper for the LSM6DS3 6-axis accelerometer + gyroscope over I²C.
// On the Grove module this lives at address 0x6A.
//
// We only use the accelerometer here. Three writes to wake it up at a
// reasonable rate; one read of six bytes per sample.

struct LSM6DS3 {
  // Register addresses (from the LSM6DS3 datasheet).
  private static let CTRL1_XL: UInt8  = 0x10  // Accelerometer control register.
  private static let OUTX_L_XL: UInt8 = 0x28  // First of six accel data bytes.

  // CTRL1_XL value: 0x60 = output data rate 416 Hz, ±2g full scale.
  // Bits: ODR_XL[7:4]=0110 (416Hz), FS_XL[3:2]=00 (±2g), reserved=00.
  private static let wakeUpValue: UInt8 = 0x60

  // For ±2g, sensitivity is 0.061 mg/LSB per the datasheet. Multiply Int16
  // raw values by this to convert to G.
  private static let sensitivityG: Float = 0.061 / 1000.0

  let device: I2CDevice

  init(bus: I2CBus, address: UInt16 = 0x6A) {
    self.device = I2CDevice(bus: bus, address: address)

    // Wake up the accelerometer.
    var setup: (UInt8, UInt8) = (Self.CTRL1_XL, Self.wakeUpValue)
    withUnsafePointer(to: &setup) { ptr in
      ptr.withMemoryRebound(to: UInt8.self, capacity: 2) { bytes in
        device.write(bytes, count: 2)
      }
    }
  }

  // Read one acceleration sample. Returns G-units per axis.
  func read() -> (x: Float, y: Float, z: Float) {
    var raw: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0, 0, 0)

    withUnsafeMutablePointer(to: &raw) { ptr in
      ptr.withMemoryRebound(to: UInt8.self, capacity: 6) { bytes in
        device.read(register: Self.OUTX_L_XL, into: bytes, count: 6)
      }
    }

    // Each axis is a little-endian Int16: low byte first, then high byte.
    let xRaw = Int16(raw.0) | (Int16(bitPattern: UInt16(raw.1)) << 8)
    let yRaw = Int16(raw.2) | (Int16(bitPattern: UInt16(raw.3)) << 8)
    let zRaw = Int16(raw.4) | (Int16(bitPattern: UInt16(raw.5)) << 8)

    return (
      x: Float(xRaw) * Self.sensitivityG,
      y: Float(yRaw) * Self.sensitivityG,
      z: Float(zRaw) * Self.sensitivityG
    )
  }
}
