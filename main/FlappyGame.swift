// Tiny Flappy-Bird-style demo for the SSD1315 OLED.
//
// The bird stays at a fixed X near the left edge. Obstacles are vertical
// rectangles that scroll right-to-left. Rolling the board (accelerometer
// X axis) maps directly to the bird's vertical position — no physics, no
// flap. Hitting an obstacle ends the game; the XIAO user button restarts.

struct FlappyGame {
  // World constants.
  static let birdX: Int = 16                                // fixed column of the bird's left edge
  static let birdSize: Int = SwiftLogoSmall.width           // assumes square (24×24)
  static let screenWidth = SSD1315.width
  static let screenHeight = SSD1315.height

  static let obstacleWidth: Int = 4
  static let obstacleScrollSpeed: Float = 1.5               // pixels per tick
  static let obstacleSpawnInterval: Int = 60                // ticks between spawns

  // Direct tilt control: bird Y position maps directly to accelerometer Y.
  // tiltY of 0 (flat) puts the bird at vertical centre. ±1 G moves it to
  // the edges. No physics, no flap.
  static let tiltSensitivity: Float = 1.0                   // 1.0 = full ±1G covers full screen height

  // Up to 4 obstacles alive at once. No heap, so a fixed array.
  static let maxObstacles = 4

  struct Obstacle {
    var x: Float
    var gapY: Int      // top of the gap
    var gapHeight: Int
    var alive: Bool
  }

  // State.
  var birdY: Float = Float(screenHeight / 2)
  var obstacles: (Obstacle, Obstacle, Obstacle, Obstacle) = (
    Obstacle(x: 0, gapY: 0, gapHeight: 0, alive: false),
    Obstacle(x: 0, gapY: 0, gapHeight: 0, alive: false),
    Obstacle(x: 0, gapY: 0, gapHeight: 0, alive: false),
    Obstacle(x: 0, gapY: 0, gapHeight: 0, alive: false)
  )
  var ticksSinceSpawn: Int = 30      // start so the first obstacle appears soon
  var rngSeed: UInt32 = 12345
  var gameOver: Bool = false

  // Pseudo-random number generator (xorshift32). No heap, no stdlib RNG.
  mutating func nextRandom() -> UInt32 {
    var x = rngSeed
    x ^= x << 13
    x ^= x >> 17
    x ^= x << 5
    rngSeed = x
    return x
  }

  mutating func reset() {
    birdY = Float(Self.screenHeight / 2)
    obstacles.0.alive = false
    obstacles.1.alive = false
    obstacles.2.alive = false
    obstacles.3.alive = false
    ticksSinceSpawn = 30
    gameOver = false
  }

  // Step the game forward one tick.
  //   tilt: accelerometer X reading in G (smoothed by caller). The Grove
  //         module's orientation means X is ~0 when the board is held flat,
  //         so a tilt of 0 leaves the bird at vertical centre.
  //   buttonJustPressed: true on the rising edge (used to restart after a crash).
  mutating func update(tilt: Float, buttonJustPressed: Bool) {
    if gameOver {
      if buttonJustPressed {
        reset()
      }
      return
    }

    // Direct tilt control: bird's Y position = mapped tilt reading.
    // Roll one way (positive tilt) → bird rises (lower Y on screen).
    // Roll the other way (negative tilt) → bird falls (higher Y on screen).
    // A tilt of 0 = bird at vertical centre.
    let centre = Float(Self.screenHeight - Self.birdSize) / 2
    let range = Float(Self.screenHeight - Self.birdSize) / 2
    var clampedTilt = tilt * Self.tiltSensitivity
    if clampedTilt > 1.0 { clampedTilt = 1.0 }
    if clampedTilt < -1.0 { clampedTilt = -1.0 }
    let newY = centre - clampedTilt * range

    // The OLED is organised into 8-pixel-tall pages. Our blit only works
    // at page boundaries (Y must be a multiple of 8), otherwise the bitmap
    // wraps. Snap to nearest valid page.
    let snappedY = (Int(newY) / 8) * 8

    birdY = Float(snappedY)

    // Hard clamp.
    if birdY < 0 { birdY = 0 }
    if birdY > Float(Self.screenHeight - Self.birdSize) {
      birdY = Float(Self.screenHeight - Self.birdSize)
    }

    // Scroll obstacles, mark off-screen ones dead.
    // Copy-mutate-write-back to avoid simultaneous-access to self.
    var o0 = obstacles.0; tickObstacle(&o0); obstacles.0 = o0
    var o1 = obstacles.1; tickObstacle(&o1); obstacles.1 = o1
    var o2 = obstacles.2; tickObstacle(&o2); obstacles.2 = o2
    var o3 = obstacles.3; tickObstacle(&o3); obstacles.3 = o3

    // Spawn.
    ticksSinceSpawn += 1
    if ticksSinceSpawn >= Self.obstacleSpawnInterval {
      ticksSinceSpawn = 0
      spawnObstacle()
    }

    // Collision.
    if checkCollision(obstacles.0) ||
       checkCollision(obstacles.1) ||
       checkCollision(obstacles.2) ||
       checkCollision(obstacles.3) {
      gameOver = true
    }
  }

  mutating func spawnObstacle() {
    // Find a dead slot.
    if !obstacles.0.alive {
      obstacles.0 = makeObstacle()
    } else if !obstacles.1.alive {
      obstacles.1 = makeObstacle()
    } else if !obstacles.2.alive {
      obstacles.2 = makeObstacle()
    } else if !obstacles.3.alive {
      obstacles.3 = makeObstacle()
    }
  }

  mutating func makeObstacle() -> Obstacle {
    let gapHeight = 32                              // generous gap
    let maxGapTop = Self.screenHeight - gapHeight - 4
    let minGapTop = 4
    let r = nextRandom()
    let gapY = minGapTop + Int(r % UInt32(maxGapTop - minGapTop))
    return Obstacle(
      x: Float(Self.screenWidth),
      gapY: gapY,
      gapHeight: gapHeight,
      alive: true
    )
  }

  func checkCollision(_ o: Obstacle) -> Bool {
    guard o.alive else { return false }
    let ox = Int(o.x)
    // Bird AABB.
    let bx0 = Self.birdX
    let bx1 = Self.birdX + Self.birdSize
    let by0 = Int(birdY)
    let by1 = Int(birdY) + Self.birdSize

    // Obstacle AABB (whole vertical strip).
    let ox0 = ox
    let ox1 = ox + Self.obstacleWidth

    // Horizontal overlap?
    if bx1 <= ox0 || bx0 >= ox1 { return false }

    // Bird is in column. Is it inside the gap?
    let gapTop = o.gapY
    let gapBottom = o.gapY + o.gapHeight
    if by0 >= gapTop && by1 <= gapBottom {
      return false
    }
    return true
  }

  mutating func render(to display: inout SSD1315) {
    display.fill(0x00)

    if gameOver {
      // Blank screen on game over for now. Press button to restart.
      display.present()
      return
    }

    // Live game: draw bird and obstacles.
    SwiftLogoSmall.bitmap.withUnsafeBufferPointer { buf in
      display.blit(
        bitmap: buf.baseAddress!,
        atX: Self.birdX, atY: Int(birdY),
        width: SwiftLogoSmall.width, height: SwiftLogoSmall.height
      )
    }

    let o0 = obstacles.0
    let o1 = obstacles.1
    let o2 = obstacles.2
    let o3 = obstacles.3
    drawObstacle(o0, display: &display)
    drawObstacle(o1, display: &display)
    drawObstacle(o2, display: &display)
    drawObstacle(o3, display: &display)

    display.present()
  }

  func drawObstacle(_ o: Obstacle, display: inout SSD1315) {
    guard o.alive else { return }
    let ox = Int(o.x)
    // Top column: 0 → gapY.
    if o.gapY > 0 {
      display.drawRect(x: ox, y: 0, width: Self.obstacleWidth, height: o.gapY)
    }
    // Bottom column: gapY+gapHeight → screen bottom.
    let bottomStart = o.gapY + o.gapHeight
    if bottomStart < Self.screenHeight {
      display.drawRect(
        x: ox,
        y: bottomStart,
        width: Self.obstacleWidth,
        height: Self.screenHeight - bottomStart
      )
    }
  }
}

// Free function — doesn't touch `self`, so it sidesteps Swift's
// exclusivity rule when called four times in a row on tuple members
// from inside a `mutating` method.
func tickObstacle(_ o: inout FlappyGame.Obstacle) {
  guard o.alive else { return }
  o.x -= FlappyGame.obstacleScrollSpeed
  if o.x + Float(FlappyGame.obstacleWidth) < 0 {
    o.alive = false
  }
}
