@_cdecl("app_main")
func main() {
  print("flappy-swift-demo: starting up")

  let bus = I2CBus(port: 0, sda: 22, scl: 23)
  print("flappy-swift-demo: I2C bus ready")

  var display = SSD1315(bus: bus)
  print("flappy-swift-demo: display initialized")

  let sensor = LSM6DS3(bus: bus)
  print("flappy-swift-demo: accelerometer initialized")

  let button = Button(gpioPin: 9)
  print("flappy-swift-demo: button initialized")

  // Light smoothing for tilt — kill noise jitter, keep response snappy.
  // We use the X axis: the board's natural orientation puts X near zero
  // when held flat, so the bird sits at vertical centre at rest.
  let smoothing: Float = 0.3
  var smoothedX: Float = 0

  // Track button rising edges for "just pressed" detection.
  var prevPressed = false

  var game = FlappyGame()

  while true {
    let tilt = sensor.read()
    smoothedX = smoothedX * smoothing + tilt.x * (1 - smoothing)

    let pressed = button.isPressed
    let justPressed = pressed && !prevPressed
    prevPressed = pressed

    game.update(tilt: smoothedX, buttonJustPressed: justPressed)
    game.render(to: &display)

    // ~30 FPS.
    vTaskDelay(33 / (1000 / UInt32(configTICK_RATE_HZ)))
  }
}
