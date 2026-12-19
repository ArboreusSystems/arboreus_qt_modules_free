[![YouTube](https://img.shields.io/badge/YouTube-@ArboreusSystems-FF0000?style=flat&logo=youtube&logoColor=white)](https://www.youtube.com/@ArboreusSystems) [![Telegram](https://img.shields.io/badge/Telegram-@ArboreusSystems-26A5E4?style=flat&logo=telegram&logoColor=white)](https://t.me/ArboreusSystems)
====================
## `ACMake` — CMake Helper Module

`ACMake` is a CMake utility module (`LANGUAGES NONE`) that provides reusable helpers for symlink management and Swift static library integration in Qt 6 projects targeting Apple platforms (iOS, iOS Simulator, and macOS).

### Setup

Add `ACMake` in your root `CMakeLists.txt` before modules that use its helpers:

```cmake
add_subdirectory(ACMake)
```

`ACMake` appends its directory to `CMAKE_MODULE_PATH` and automatically includes `AFilesystem.cmake` and `ASwift.cmake`, making all functions available globally across subdirectories.

---

### `AFilesystem.cmake`

Provides safe, portable symlink creation utilities with path validation.

#### `fCreateSymlink`

Creates a symbolic link using a relative path from `LINK`'s parent directory to `TARGET`, automatically creating missing parent directories.

**Signature:**
```cmake
fCreateSymlink(
    TARGET <path>
    LINK <path>
)
```

**Arguments:**
* **`TARGET`** *(Required)*: Path to the existing target file or directory (relative paths are resolved against `CMAKE_CURRENT_SOURCE_DIR`).
* **`LINK`** *(Required)*: Path where the symbolic link will be created (relative paths are resolved against `CMAKE_CURRENT_SOURCE_DIR`).

**Safety Rules:**
* Fails with `FATAL_ERROR` if `TARGET` does not exist.
* Replaces an existing symlink at `LINK`, but fails with `FATAL_ERROR` if a regular file or directory already exists at `LINK`.

**Example:**
```cmake
fCreateSymlink(
    TARGET "\${CMAKE_CURRENT_SOURCE_DIR}/Resources/Config.json"
    LINK "\${CMAKE_BINARY_DIR}/staging/Config.json"
)
```

---

#### `fCreateSymlinksForTarget`

Creates symbolic links in `DESTINATION` for a list of relative file paths stored in target properties.

**Signature:**
```cmake
fCreateSymlinksForTarget(
    TARGET <target>
    BASE_DIR <property-name>
    FILES <property-name>
    DESTINATION <dir>
)
```

**Arguments:**
* **`TARGET`** *(Required)*: Name of an existing CMake target.
* **`BASE_DIR`** *(Required)*: Target property name holding the base source directory path.
* **`FILES`** *(Required)*: Target property name holding a list of file paths relative to `BASE_DIR`.
* **`DESTINATION`** *(Required)*: Destination root directory where symlinks will be created (relative paths are resolved against `CMAKE_CURRENT_SOURCE_DIR`).

**Safety Rules:**
* Rejects absolute paths in `FILES`.
* Normalizes paths and fails with `FATAL_ERROR` if any path attempts to escape `DESTINATION` via `..`.

**Example:**
```cmake
set_target_properties(\${A_NAME_TARGET}
    PROPERTIES
	A_PUBLIC_HEADERS_DIR "\${CMAKE_CURRENT_SOURCE_DIR}/Include"
	A_PUBLIC_HEADERS "Core/Module.h;Core/Types.h"
)

fCreateSymlinksForTarget(
    TARGET \${A_NAME_TARGET}
    BASE_DIR A_PUBLIC_HEADERS_DIR
    FILES A_PUBLIC_HEADERS
    DESTINATION "\({CMAKE_BINARY_DIR}/include/\){A_NAME_TARGET}"
)
```

---

### `ASwift.cmake`

Provides Swift static library integration for Qt 6 targets on Apple platforms without interfering with `AUTOMOC`, `AUTOUIC`, `AUTORCC`, or precompiled headers.

#### `fSwiftTest`

Prints a status message confirming that `ASwift.cmake` is loaded and available.

```cmake
fSwiftTest()
```

---

#### `fAddSwiftLibrary`

Compiles a list of `.swift` source files into a dedicated `STATIC` library (`<TARGET>Swift` by default) with Qt's `AUTOMOC`/`AUTOUIC`/`AUTORCC` disabled, links it `PUBLIC` into `TARGET`, and configures Swift runtime library paths and `@executable_path` rpaths for both Xcode and Ninja generators.

**Signature:**
```cmake
fAddSwiftLibrary(
    TARGET <target>
    SOURCES <file1> [<file2> ...]
    [NAME <swift-target-name>]
    [SWIFT_VERSION <version>]
    [INCLUDE_DIRS <dir1> [<dir2> ...]]
    [FRAMEWORK_DIRS <dir1> [<dir2> ...]]
    [CXX_INTEROP]
    [OBJC_BRIDGING_HEADER <header-path>]
)
```

**Arguments:**
* **`TARGET`** *(Required)*: Existing CMake target (`STATIC_LIBRARY`, `SHARED_LIBRARY`, or `EXECUTABLE`) that will link the Swift library.
* **`SOURCES`** *(Required)*: List of `.swift` source files to compile.
* **`NAME`** *(Optional)*: Custom name for the generated Swift target. Defaults to `<TARGET>Swift`.
* **`SWIFT_VERSION`** *(Optional)*: Swift language version (`Swift_LANGUAGE_VERSION` and `XCODE_ATTRIBUTE_SWIFT_VERSION`). Defaults to `5.0`.
* **`INCLUDE_DIRS`** *(Optional)*: Header search paths (`-I`) for C++ interoperability and Objective-C bridging headers.
* **`FRAMEWORK_DIRS`** *(Optional)*: Framework search paths (`-F`) propagated to both compile and link steps.
* **`CXX_INTEROP`** *(Optional)*: Enables Swift/C++ interoperability (`-cxx-interoperability-mode=default`).
* **`OBJC_BRIDGING_HEADER`** *(Optional)*: Path to an Objective-C bridging header for calling Objective-C/Objective-C++ code from Swift (resolved against `CMAKE_CURRENT_SOURCE_DIR`).

**Prerequisites:**
* `enable_language(Swift)` must be called before invoking `fAddSwiftLibrary()`.
* Requires the `Xcode` or `Ninja` CMake generator.

**Example — External Framework Integration (e.g., RevenueCat on iOS):**
```cmake
if(IOS)
    enable_language(Swift)

    fAddSwiftLibrary(
	TARGET \${A_NAME_TARGET}
	SOURCES
	    "\${CMAKE_CURRENT_SOURCE_DIR}/Driver/IOS/PurchaseBridge.swift"
	FRAMEWORK_DIRS
	    "\${CMAKE_CURRENT_SOURCE_DIR}/3dPart/RevenueCat/IOS/Device"
    )
endif()
```

**Example — Swift with C++ Interoperability & Objective-C Bridging Header:**
```cmake
if(APPLE)
    enable_language(Swift)

    fAddSwiftLibrary(
	TARGET \${A_NAME_TARGET}
	NAME \${A_NAME_TARGET}CustomSwift
	SWIFT_VERSION 5.9
	SOURCES
	    "\${CMAKE_CURRENT_SOURCE_DIR}/IOS/NativeBridge.swift"
	CXX_INTEROP
	INCLUDE_DIRS
	    "\${CMAKE_CURRENT_SOURCE_DIR}/Bridge"
	OBJC_BRIDGING_HEADER
	    "Bridge/NativeBridge-Bridging-Header.h"
    )
endif()
```

## Support developing 

If you like this module, you could be supporting it:
* via [![Tribute](https://img.shields.io/badge/Tribute-Donate-2CA5E0?style=flat)](https://web.tribute.tg/d/W0E)
* via [![Telegram](https://img.shields.io/badge/Telegram-Donate-26A5E4?style=flat&logo=telegram&logoColor=white)](https://t.me/tribute/app?startapp=dW0E)
* just by giving the star to this repository

## Author

* **Arboreus Systems** – [arboreus.systems](https://arboreus.systems)
* **Alexandr Kirilov** – [alexandr.kirilov.center](https://alexandr.kirilov.center/)

## License

Provided under this repository defined license.