# MomosLauncher

A Qt 6 / QML launcher for Android TV (branded "ATV Launcher"): app grid and drawer, widgets
(digital clock, weather, prayer times), backgrounds, and accessibility for hardware remotes.

- **Stack** — Qt 6.12 (QML + C++17), CMake
- **Platforms** — Android (primary), macOS for the desktop dev loop

## Build

```bash
git submodule update --init --recursive

cmake -G Ninja -DCMAKE_PREFIX_PATH="$HOME/Qt/6.12.0/macos" -DCMAKE_BUILD_TYPE=Debug -B build_macos .
cmake --build build_macos
```

The Android build, the test tiers and the device matrix are documented in [`AGENTS.md`](AGENTS.md).

## License

This program is free software: you can redistribute it and/or modify it under the terms of the
GNU General Public License as published by the Free Software Foundation, either version 2 of the
License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without
even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
[GNU General Public License, version 2](LICENSE) for more details.

Copyright (C) 2026 Saif Awainia
