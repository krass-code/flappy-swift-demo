if(WIN32)
  set(devnull NUL)
else()
  set(devnull /dev/null)
endif()

idf_component_register(
    SRCS ${devnull}
    PRIV_INCLUDE_DIRS "."
    PRIV_REQUIRES idf_swift esp_driver_i2c esp_driver_gpio
)

idf_component_register_swift(
    ${COMPONENT_LIB}
    BRIDGING_HEADER ${CMAKE_CURRENT_LIST_DIR}/BridgingHeader.h
    SRCS Main.swift I2CBus.swift SSD1315.swift SSD1315+Init.swift SwiftLogoSmall.swift LSM6DS3.swift Button.swift FlappyGame.swift
)
