# MomosLauncher - Project Analysis

## Project Overview

MomosLauncher is a custom Android TV (ATV) launcher application developed by MomosLab. It provides a modern, widget-enabled home screen experience specifically designed for Android TV platforms, with additional support for macOS during development.

## Technology Stack

### Core Technologies
- **Framework**: Qt 6.12 with QML (single version everywhere — Mac, CI, emulator, box)
- **Programming Languages**:
  - QML (User Interface)
  - C++ (Backend/Platform Integration)
  - Java (Android-specific functionality)
- **Build System**: CMake
- **Target Platforms**:
  - Android TV (Primary)
  - macOS (Saif's dev loop — not a test tier since 2026-10-11)

### Key Dependencies
- Qt6::Quick (QML engine)
- Qt6::Widgets (macOS support)
- Android SDK (min 28 / target 34)
- OpenSSL (Network security)

## Project Structure

```
momoslauncher/
├── android/                    # Android-specific configuration
│   ├── AndroidManifest.xml    # App permissions and activities
│   ├── src/                   # Java source code
│   └── ssl/                   # SSL libraries for Android
├── launcher/                   # Main launcher module
│   ├── Launcher.qml           # Primary launcher interface
│   ├── FavgridDelegate.qml    # Grid view for favorites
│   ├── FavlistDelegate.qml    # List view for favorites
│   └── AddingListDrawer.qml   # App addition interface
├── widgets/                    # Widget system
│   ├── digitalClock/          # Clock widget
│   ├── simpleWeather/         # Weather widget
│   └── weekWeather/           # Extended weather widget
├── qmlPrayerTimes/            # Islamic prayer times module
├── services/                   # Backend services
│   └── Http.qml              # HTTP communication
├── pages/                      # UI pages/screens
├── controls/                   # Custom UI controls
├── src/                       # C++ source code
│   ├── platform.cpp/.h       # Platform abstraction
│   └── iconprovider.cpp/.h   # Icon handling
├── Main.qml                   # Application entry point
├── DataModel.qml              # Data management
└── CMakeLists.txt             # Build configuration
```

## Core Features

### 1. Launcher Interface
- **Customizable Home Screen**: Users can arrange favorite applications
- **Multiple View Modes**: Grid and list views for app organization
- **Focus Management**: TV-friendly navigation using remote controls
- **Inactivity Timer**: Auto-dimming after 60 seconds of inactivity

### 2. Widget System
- **Modular Architecture**: Pluggable widget system
- **Built-in Widgets**:
  - Digital Clock
  - Weather Information (current and weekly)
  - Islamic Prayer Times
- **Layout Management**: 6-position widget layout system
- **Dynamic Loading**: Widgets can be added/removed at runtime

### 3. Location Services
- **Automatic Location Detection**: IP-based geolocation using ipapi.com
- **Manual Location Selection**: Country and city picker
- **Google Places Integration**: City autocomplete using Google Places API
- **Cached Data**: Countries data stored locally for offline access

### 4. Background Management
- **Multiple Background Types**:
  - Solid colors
  - Gradient backgrounds
  - Custom images
- **Dynamic Sources**: Support for remote image URLs
- **Author Attribution**: Image source and author tracking

### 5. Settings & Configuration
- **Persistent Settings**: Qt Settings framework integration
- **Country/City Selection**: Location-based service configuration
- **Accessibility Options**: Home button remapping
- **First Launch Tour**: Interactive UI tutorial system

### 6. Android TV Integration
- **Leanback Launcher**: Designed for TV interface standards
- **Home Button Handling**: Custom home button behavior
- **Accessibility Service**: Advanced key handling and app monitoring
- **Package Change Detection**: Automatic app list updates

## Architecture Patterns

### 1. Modular Design
- **QML Modules**: Each major component is a separate QML module
- **Plugin Architecture**: Widgets are implemented as loadable plugins
- **Service Layer**: HTTP and platform services abstracted

### 2. Data Management
- **Centralized Data Model**: DataModel.qml manages application state
- **Settings Persistence**: Qt Settings for configuration storage
- **Network Integration**: RESTful API communication for external data

### 3. Platform Abstraction
- **Platform Layer**: C++ classes handle platform-specific functionality
- **QML Integration**: Platform services exposed to QML through context properties
- **Conditional Compilation**: Platform-specific code compilation

## Build & Deployment

### Build Configuration
- **CMake-based**: Modern build system with Qt integration
- **Multi-platform**: Supports Android and macOS builds
- **Version Management**: Git-based version code generation
- **Resource Management**: QML compilation and resource bundling

### Android Deployment
- **Package Name**: `com.momoslab.momosLauncher`
- **Launcher Category**: HOME and LEANBACK_LAUNCHER intents
- **Permissions**:
  - BIND_ACCESSIBILITY_SERVICE
  - QUERY_ALL_PACKAGES
  - Network access for location services
- **SSL Support**: Bundled SSL libraries for secure communications

### Development Features
- **Debug Timing**: Performance monitoring in debug builds
- **macOS Support**: Development and testing on macOS
- **Hot Reload**: QML development with live updates

## Key Components

### 1. Main.qml (`Main.qml:1`)
- Application entry point and window management
- Inactivity handling and focus management
- Component lifecycle coordination

### 2. Launcher Module (`launcher/Launcher.qml:1`)
- Primary launcher interface
- App grid/list management
- Touch and remote control input handling

### 3. Data Model (`DataModel.qml:1`)
- Location services integration
- Settings management
- Network communication for country/city data

### 4. Platform Services (`src/platform.cpp:1`)
- Android accessibility service integration
- Platform-specific functionality
- Icon provider for app icons

## API Integrations

### External Services
- **Google Places API**: City autocomplete and geocoding
- **ipapi.com**: Automatic location detection
- **restcountries.com**: Country information and flags
- **Custom Image CDN**: Background image hosting

### API Keys (Note: These should be secured)
- Google API Key: Used for Places API
- ipapi Key: Used for IP geolocation

## Development Workflow

### Build Commands
```bash
# Configure CMake
cmake -B build -DCMAKE_BUILD_TYPE=Release

# Build project
cmake --build build

# Android deployment (requires Android SDK)
# Deploy through Qt Creator or command line tools
```

### Testing
Automated — full how-to in `tests/README.md`:
- **Unit** — `tests/run-unit.sh` (prayer times) + `tests/run-unit-app.sh` (app QML through the stub harness)
- **Visual walk** — `tests/scenes/` scene folders replayed on the Mac's headless 1080p emulator
- **Device / perf** — nightly on the real TV box (CI job; results published to issue #9)
- **Dispatcher** — `tests/dispatch.sh <base> <head>` picks the covering suites for a diff

## Security Considerations

### Data Privacy
- **Location Data**: Users can manually override automatic location detection
- **Network Requests**: All API calls use HTTPS where possible
- **Local Storage**: Settings stored locally using Qt Settings

### Permissions
- **Minimal Permissions**: Only requests necessary Android permissions
- **Accessibility Service**: Used for home button remapping functionality
- **Network Access**: Required for location and weather services

## Future Considerations

### Potential Improvements
1. **API Key Security**: Move API keys to secure configuration
2. **Offline Mode**: Enhanced offline functionality for core features
3. **Widget SDK**: Public API for third-party widget development
4. **Multi-language Support**: Internationalization framework
5. **Performance Optimization**: Further reduce startup time
6. **Cloud Sync**: Settings synchronization across devices

### Maintenance
- **Regular Updates**: Keep Qt framework and dependencies updated
- **API Monitoring**: Monitor external API availability and changes
- **Testing**: Expand automated testing coverage
- **Documentation**: Maintain API documentation for custom components

---

## Development Guidelines

### Commit Messages
- Keep commit messages short and descriptive
- Use present tense ("Add feature" not "Added feature")
- No need for Claude attribution in commit messages
- Focus on what the change does, not how it was made

---

This project represents a well-structured, modern approach to Android TV launcher development, leveraging Qt's cross-platform capabilities while maintaining platform-specific optimizations for the Android TV ecosystem.