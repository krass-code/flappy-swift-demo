// Swift wrapper for a GPIO input button. Active-low (pressed = 0).
// The XIAO ESP32-C6 user button is on GPIO 9.

struct Button {
  var pin: gpio_num_t

  init(gpioPin: Int) {
    pin = gpio_num_t(Int32(gpioPin))
    guard gpio_reset_pin(pin) == ESP_OK else { fatalError("cannot reset button") }
    guard gpio_set_direction(pin, GPIO_MODE_INPUT) == ESP_OK else { fatalError("cannot set button direction") }
    guard gpio_set_pull_mode(pin, GPIO_PULLUP_ONLY) == ESP_OK else { fatalError("cannot set button pull mode") }
  }

  var isPressed: Bool {
    gpio_get_level(pin) == 0
  }
}
