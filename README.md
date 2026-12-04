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

Copyright (C) 2026 Saif Awainia

Licensed under the Apache License, Version 2.0 (the "License"); you may not use this file
except in compliance with the License. You may obtain a copy of the License at

    https://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software distributed under the
License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND,
either express or implied. See the License for the specific language governing permissions
and limitations under the License.

Qt 6 is used unmodified and dynamically linked under its own LGPLv3 terms; see NOTICE.
