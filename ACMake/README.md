[![YouTube](https://img.shields.io/badge/YouTube-@ArboreusSystems-FF0000?style=flat&logo=youtube&logoColor=white)](https://www.youtube.com/@ArboreusSystems) [![Telegram](https://img.shields.io/badge/Telegram-@ArboreusSystems-26A5E4?style=flat&logo=telegram&logoColor=white)](https://t.me/ArboreusSystems)
====================
## `ACMake` — CMake Helper Module

`ACMake` is a CMake utility module (`LANGUAGES NONE`). It provides reusable helpers for symlink management and for adding Swift static libraries to Qt 6 projects on Apple platforms (macOS, iOS, iOS Simulator and Mac Catalyst).

### Setup

In your root `CMakeLists.txt`, find Qt first, then add `ACMake` before any module that uses its helpers:

```cmake
cmake_minimum_required(VERSION 3.24)
project(MyProject LANGUAGES CXX)

# Required in the top level CMakeLists.txt when ASwift.cmake is used,
# see "Qt framework builds and -idirafter" below
find_package(Qt6 REQUIRED COMPONENTS Core)

add_subdirectory(ACMake)
add_subdirectory(MyModule)
```

`ACMake` appends its directory to `CMAKE_MODULE_PATH` and includes `AFileSystem.cmake` and `ASwift.cmake` itself. Their functions are then available in every subdirectory added after it. Both files use `include_guard(GLOBAL)`, so including them again is harmless.

---

### `AFileSystem.cmake`

Provides safe, portable symlink creation utilities with path validation.

#### `fFileSystemTest`

Prints a status message confirming that `AFileSystem.cmake` is loaded.

```cmake
fFileSystemTest()
```

---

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
    TARGET "${CMAKE_CURRENT_SOURCE_DIR}/Resources/Config.json"
    LINK "${CMAKE_BINARY_DIR}/staging/Config.json"
)
```

---

#### `fCreateSymlinksForTarget`

Creates symbolic links in `DESTINATION` for a list of relative file paths stored in target properties. A module stores its files in its own target properties, and the project that consumes the module decides where they are linked. A typical use is placing a module's Android Java sources into the application's Android package source directory.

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

**Example — module side:**
```cmake
set_target_properties(${A_NAME_TARGET}
    PROPERTIES
        A_ANDROID_JAVA_DIR "${CMAKE_CURRENT_SOURCE_DIR}/Driver/Android/Java"
        A_ANDROID_JAVA_FILES "systems/arboreus/amodule/AModuleNative.java"
)
```

**Example — application side:**
```cmake
if(ANDROID)
    fCreateSymlinksForTarget(
        TARGET AModule
        BASE_DIR A_ANDROID_JAVA_DIR
        FILES A_ANDROID_JAVA_FILES
        DESTINATION "${CMAKE_CURRENT_SOURCE_DIR}/Android/src"
    )
endif()
```

---

### `ASwift.cmake`

Adds Swift sources to Qt 6 targets on Apple platforms. The Swift sources are compiled into their own `STATIC` library, so they don't interfere with `AUTOMOC`, `AUTOUIC`, `AUTORCC` or precompiled headers of the Qt target. It works with the Xcode, Ninja and Ninja Multi-Config generators, in Debug and Release.

#### `fSwiftTest`

Prints a status message confirming that `ASwift.cmake` is loaded.

```cmake
fSwiftTest()
```

---

#### `fAddSwiftLibrary`

Compiles the given `.swift` sources into a `STATIC` library (`<TARGET>Swift` by default) with Qt's `AUTOMOC`, `AUTOUIC` and `AUTORCC` turned off. Links it into `TARGET`, together with the Swift runtime search paths and rpaths.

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
* **`TARGET`** *(Required)*: Existing target that links the Swift library. Any type (static, shared, module, object, executable or interface library) and `ALIAS` targets are accepted. Imported targets are rejected.
* **`SOURCES`** *(Required)*: `.swift` source files, absolute or relative to `CMAKE_CURRENT_SOURCE_DIR`. A missing file or a non `.swift` file is a `FATAL_ERROR`.
* **`NAME`** *(Optional)*: Name of the generated Swift library. Defaults to `<TARGET>Swift`.
* **`SWIFT_VERSION`** *(Optional)*: Swift language version: `4`, `4.2`, `5` or `6`; `5.0` and `6.0` are accepted too. Defaults to `5`. It is passed to `swiftc` as `5` and to Xcode as `5.0`, the form each one expects.
* **`INCLUDE_DIRS`** *(Optional)*: Header search paths (`-I`) for C++ interoperability and Objective-C bridging headers.
* **`FRAMEWORK_DIRS`** *(Optional)*: Framework search paths (`-F`), applied to both the compile and link steps.
* **`CXX_INTEROP`** *(Optional)*: Enables Swift/C++ interoperability (`-cxx-interoperability-mode=default`).
* **`OBJC_BRIDGING_HEADER`** *(Optional)*: Objective-C bridging header for calling Objective-C/Objective-C++ code from Swift, relative to `CMAKE_CURRENT_SOURCE_DIR` or absolute.

**Requirements:**
* Apple platforms only: macOS, iOS, iOS Simulator and Mac Catalyst. Any other platform is a `FATAL_ERROR`, so guard the call with `if(APPLE)` or `if(IOS)`.
* Generator `Xcode`, `Ninja` or `Ninja Multi-Config`. `Unix Makefiles` can't build Swift, and the function stops with an error.
* Call it at file scope: in a `CMakeLists.txt` or an `include()`d file, not from inside a `function()`. It is a macro because `enable_language(Swift)` must run at the caller's file scope.
* `find_package(Qt6 ...)` in the top level `CMakeLists.txt` (see below).

**What it handles itself:**
* **Enabling Swift.** You don't need to call `enable_language(Swift)`. When the calling directory has no Swift build rules, the function checks that a Swift compiler exists and enables Swift there. CMake's Swift rules are per directory, so this happens even when another directory already enabled Swift. Parent directories' C/C++ targets can link the library without enabling Swift themselves.
* **Repeated calls.** A second call for the same `TARGET` and `NAME` does nothing. A `NAME` already owned by another target is an error.
* **Options `swiftc` rejects.** Directory compile options (`add_compile_options`) and, outside Xcode, compile definitions with values (`add_compile_definitions(A=1)`) are kept away from the Swift library.
* **Swift runtime linking.** It adds runtime library search paths and rpaths for Xcode, macOS, iOS, iOS Simulator and Mac Catalyst. Outside Xcode, Mac Catalyst is detected from an `*-apple-ios*-macabi` target in `CMAKE_<LANG>_COMPILER_TARGET` or `CMAKE_<LANG>_FLAGS`. These options are added only when the final link isn't done by `swiftc`, which adds the runtime itself and rejects raw `-Wl,` options.
* **The Qt `-idirafter` option.** It restricts this option to non Swift sources (see below).

**Example — Swift driver inside a Qt module:**

The C++ side calls Swift functions exported with `@_cdecl` through `extern "C"` declarations, so no bridging header or C++ interop is needed.

```cmake
qt_add_library(${A_NAME_TARGET} STATIC ${${A_PREFIX}_SOURCES})

if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    fAddSwiftLibrary(
        TARGET ${A_NAME_TARGET}
        SOURCES "Driver/IOS/amoduledriverios.swift"
    )
elseif(APPLE)
    fAddSwiftLibrary(
        TARGET ${A_NAME_TARGET}
        SOURCES "Driver/MacOS/amoduledrivermacos.swift"
    )
endif()
```

**Example — External framework (e.g. RevenueCat on iOS):**
```cmake
if(IOS)
    fAddSwiftLibrary(
        TARGET ${A_NAME_TARGET}
        SOURCES
            "${CMAKE_CURRENT_SOURCE_DIR}/Driver/IOS/PurchaseBridge.swift"
        FRAMEWORK_DIRS
            "${CMAKE_CURRENT_SOURCE_DIR}/3dPart/RevenueCat/IOS/Device"
    )
endif()
```

**Example — Swift with C++ interoperability and an Objective-C bridging header:**
```cmake
if(APPLE)
    fAddSwiftLibrary(
        TARGET ${A_NAME_TARGET}
        NAME ${A_NAME_TARGET}CustomSwift
        SWIFT_VERSION 5
        SOURCES
            "${CMAKE_CURRENT_SOURCE_DIR}/IOS/NativeBridge.swift"
        CXX_INTEROP
        INCLUDE_DIRS
            "${CMAKE_CURRENT_SOURCE_DIR}/Bridge"
        OBJC_BRIDGING_HEADER
            "Bridge/NativeBridge-Bridging-Header.h"
    )
endif()
```

---

#### Qt framework builds and `-idirafter` ([QTBUG-154000](https://qt-project.atlassian.net/browse/QTBUG-154000))

Qt framework builds for Apple platforms (the default for iOS and macOS) add `SHELL:-idirafter <Qt>/include` to `Qt6::Platform`'s `INTERFACE_COMPILE_OPTIONS` without a language guard. Every target linking Qt then passes it to `swiftc` as well, and the Swift compile fails:

```
error: Driver threw unknown argument: '-idirafter' without emitting errors.
```

The option comes from `qt_internal_setup_public_platform_target` in Qt's `cmake/QtPlatformTargetHelpers.cmake`. It is reported as [QTBUG-154000](https://qt-project.atlassian.net/browse/QTBUG-154000).

`fAddSwiftLibrary` works around it. It wraps the option in `$<$<NOT:$<COMPILE_LANGUAGE:Swift>>:...>`, the way Qt already guards `-fPIC`. C, C++ and Objective-C sources still get it. The workaround runs once immediately and once more at the end of the top level configuration.

> **Important:** Call `find_package(Qt6 ...)` in the top level `CMakeLists.txt`. Qt's imported targets are per directory. When sibling directories each call `find_package(Qt6)` without a parent having done it, each one gets its own copy of `Qt6::Platform`. The copy in a directory that doesn't call `fAddSwiftLibrary` stays unguarded, and its Swift compile still fails with `-idirafter`. With Qt found at the top level, every directory shares one guarded `Qt6::Platform`.

Once a Qt release fixes QTBUG-154000, the workaround finds nothing to wrap and changes nothing.

---

#### `fSwiftGuardQt`

Applies the `-idirafter` workaround above to `Qt6::Platform` and `Qt::Platform`. `fAddSwiftLibrary` calls it for you. Call it directly only if Swift targets that link Qt are created some other way.

```cmake
fSwiftGuardQt()
```

---

#### `fSwiftExcludeOptions`

The general tool behind the workarounds. It keeps options of a target or directory property away from Swift sources by wrapping each matching option in `$<$<NOT:$<COMPILE_LANGUAGE:Swift>>:...>`.

* Options that are already generator expressions, including nested ones split across list items, are left as they are.
* Calling it again changes nothing.
* It does nothing if the target doesn't exist.

**Signature:**
```cmake
fSwiftExcludeOptions(
    TARGET <target> | DIRECTORY <dir>
    PROPERTY <property>
    [MATCHES <regex1> [<regex2> ...]]
)
```

**Arguments:**
* **`TARGET`** / **`DIRECTORY`** *(One is required)*: Target (imported and `ALIAS` targets included) or directory to change.
* **`PROPERTY`** *(Required)*: Property to filter, e.g. `COMPILE_OPTIONS`, `INTERFACE_COMPILE_OPTIONS` or `COMPILE_DEFINITIONS`.
* **`MATCHES`** *(Optional)*: Only wrap options matching one of these regular expressions. Without it, every plain option is wrapped.

**Example:**
```cmake
fSwiftExcludeOptions(
    TARGET SomeThirdParty::Lib
    PROPERTY INTERFACE_COMPILE_OPTIONS
    MATCHES "^-fno-exceptions$" "^-Wno-"
)
```

---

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