# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-22

First version prepared for public release. No binaries are published yet.

### Added

- Offline infrared remote for TVs, air conditioners, sound systems, projectors,
  fans and LED lights
- Database of 130 recorded remotes built from the CC0 part of Flipper-IRDB
- Encoders for NEC, NECext, NEC42, Samsung32, RC5, RC5X, RC6, SIRC, SIRC15,
  SIRC20, Kaseikyo and Pioneer
- Air conditioner state encoders for Gree, Midea, Coolix, LG, Samsung, Daikin,
  Mitsubishi and Vestel, adapted from IRremoteESP8266 and tested against it
- Typo-tolerant brand search and a pairing wizard
- Saved remotes that remember air conditioner settings
- 20 languages, including right-to-left Arabic and Persian
- Light and dark themes, large text and screen reader support
- A licence screen with the licences of the app and of what it contains
- Contributor documentation and third-party notices

### Changed

- The launcher icon is an original remote control drawing
- Saved remotes and the chosen language are excluded from Android cloud backup

### Fixed

- Commands were dropped on phones that report single carrier frequencies when a
  protocol used a frequency in between; the closest supported one is now used
- Remote control screens now say when a command could not be sent
- The pairing wizard no longer carries a send error over to the next set of codes
- A Toshiba air conditioner key was labelled "Lock"; it holds the airflow
  direction and is now labelled that way
- The OK key of the TV direction pad is now translated like other OK keys

[0.1.0]: https://github.com/Umida0105/home-remote
