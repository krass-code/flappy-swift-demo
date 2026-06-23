// A Swift overlay for ESP-IDF's I²C master driver.
// Hides handle pointers, byte arrays, and esp_err_t return codes
// behind a typed Swift API.

struct I2CBus {
  var handle: i2c_master_bus_handle_t?

  init(port: Int, sda: Int, scl: Int, frequency: Int = 400_000) {
    var config = i2c_master_bus_config_t()
    config.i2c_port = i2c_port_num_t(Int32(port))
    config.sda_io_num = gpio_num_t(Int32(sda))
    config.scl_io_num = gpio_num_t(Int32(scl))
    config.clk_source = I2C_CLK_SRC_DEFAULT
    config.glitch_ignore_cnt = 7
    config.flags.enable_internal_pullup = 1

    guard i2c_new_master_bus(&config, &handle) == ESP_OK else {
      fatalError("cannot initialize I2C bus")
    }
  }
}

struct I2CDevice {
  var handle: i2c_master_dev_handle_t?

  init(bus: I2CBus, address: UInt16, frequency: Int = 400_000) {
    var config = i2c_device_config_t()
    config.dev_addr_length = I2C_ADDR_BIT_LEN_7
    config.device_address = address
    config.scl_speed_hz = UInt32(frequency)

    guard i2c_master_bus_add_device(bus.handle, &config, &handle) == ESP_OK else {
      fatalError("cannot add I2C device at address \(address)")
    }
  }

  // Write bytes to the device. The first byte is typically a register address.
  func write(_ bytes: UnsafePointer<UInt8>, count: Int) {
    guard i2c_master_transmit(handle, bytes, count, 1000) == ESP_OK else {
      fatalError("I2C write failed")
    }
  }

  // Write a single register address, then read N bytes back. The standard
  // "read this register" pattern for most I²C sensors.
  func read(register: UInt8, into buffer: UnsafeMutablePointer<UInt8>, count: Int) {
    var reg = register
    guard i2c_master_transmit_receive(handle, &reg, 1, buffer, count, 1000) == ESP_OK else {
      fatalError("I2C read failed")
    }
  }
}
