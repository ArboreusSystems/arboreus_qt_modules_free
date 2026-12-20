[![YouTube](https://img.shields.io/badge/YouTube-@ArboreusSystems-FF0000?style=flat&logo=youtube&logoColor=white)](https://www.youtube.com/@ArboreusSystems) [![Telegram](https://img.shields.io/badge/Telegram-@ArboreusSystems-26A5E4?style=flat&logo=telegram&logoColor=white)](https://t.me/ArboreusSystems)
====================
## `ACMake` — CMake Helper Module

`ACMake` is a CMake utility module (`LANGUAGES NONE`) for Qt 6 projects. It provides:

* **`AFileSystem.cmake`** — safe, portable symlink creation.
* **`AApple.cmake`** — Swift static libraries for Qt targets on Apple platforms (macOS, iOS, iOS Simulator and Mac Catalyst).
* **`AAndroid.cmake`** — Android parts of libraries (Java / Kotlin, AIDL, resources, assets, AAR / JAR, manifest, ProGuard rules, Gradle scripts) linked into every Android application that uses them.

### Setup

In your root `CMakeLists.txt`, find Qt first, then add `ACMake` before any module that uses its helpers:

```cmake
cmake_minimum_required(VERSION 3.30)
project(MyProject LANGUAGES CXX)

# Required in the top level CMakeLists.txt when AApple.cmake is used,
# see "Qt framework builds and -idirafter" below
find_package(Qt6 REQUIRED COMPONENTS Core)

add_subdirectory(ACMake)
add_subdirectory(MyModule)
```

`ACMake` requires CMake 3.30. It appends its directory to `CMAKE_MODULE_PATH` and includes `AFileSystem.cmake`, `AApple.cmake` and `AAndroid.cmake` itself. Their functions are then available in every subdirectory added after it. All files use `include_guard(GLOBAL)`, so including them again is harmless, and adding `ACMake` twice is skipped.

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

Creates symbolic links in `DESTINATION` for a list of relative file paths stored in target properties. A module stores its files in its own target properties, and the project that consumes the module decides where they are linked. `fAndroidAddLibrary` (see `AAndroid.cmake`) uses it to link Android parts into application packages.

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
        A_CONFIG_DIR "${CMAKE_CURRENT_SOURCE_DIR}/Config"
        A_CONFIG_FILES "default.json;profiles/debug.json"
)
```

**Example — application side:**
```cmake
fCreateSymlinksForTarget(
    TARGET AModule
    BASE_DIR A_CONFIG_DIR
    FILES A_CONFIG_FILES
    DESTINATION "${CMAKE_CURRENT_BINARY_DIR}/Config"
)
```

> For Android parts use `fAndroidAddLibrary` instead: it finds the applications, links, checks and cleans up by itself.

---

### `AApple.cmake`

Adds Swift sources to Qt 6 targets on Apple platforms. The Swift sources are compiled into their own `STATIC` library, so they don't interfere with `AUTOMOC`, `AUTOUIC`, `AUTORCC` or precompiled headers of the Qt target. It works with the Xcode, Ninja and Ninja Multi-Config generators, in Debug and Release.

#### `fSwiftTest`

Prints a status message confirming that the Swift helpers are loaded.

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

### `AAndroid.cmake`

Lets a library carry its own Android parts. The library registers them once; every Android application that links the library gets them in its Android package directory (`QT_ANDROID_PACKAGE_SOURCE_DIR`) as symlinks, where Qt's `build.gradle` picks them up. The application's `CMakeLists.txt` calls nothing.

#### `fAndroidTest`

Prints a status message confirming that `AAndroid.cmake` is loaded.

```cmake
fAndroidTest()
```

---

#### `fAndroidAddLibrary`

Registers the Android parts of a library. At the end of the top level configuration, every application target with `QT_ANDROID_PACKAGE_SOURCE_DIR` that links the library, directly or through other libraries and `ALIAS` targets, gets them linked into its package directory:

| Argument | Linked as | Content |
|---|---|---|
| `JAVA_DIR` / `JAVA_FILES` | `<package>/src/<file>` | Java and Kotlin sources |
| `AIDL_DIR` / `AIDL_FILES` | `<package>/aidl/<file>` | AIDL interfaces |
| `RES_DIR` / `RES_FILES` | `<package>/res/<file>` | Android resources |
| `ASSETS_DIR` / `ASSETS_FILES` | `<package>/assets/<file>` | Raw assets |
| `LIBS_DIR` / `LIBS_FILES` | `<package>/libs/<file>` | Prebuilt AAR / JAR files |
| `MANIFEST`, `PROGUARD` | `<package>/libs/<target>.aar` | Library manifest and consumer ProGuard / R8 rules |
| `GRADLE` | `<package>/aandroid/<target>/<file>` | Gradle script: dependencies, plugins, `android { }` settings |

**Signature:**
```cmake
fAndroidAddLibrary(
    TARGET <target>
    [JAVA_DIR <dir> [JAVA_FILES <file1> ...]]
    [AIDL_DIR <dir> [AIDL_FILES <file1> ...]]
    [RES_DIR <dir> [RES_FILES <file1> ...] [RES_PREFIX]]
    [ASSETS_DIR <dir> [ASSETS_FILES <file1> ...]]
    [LIBS_DIR <dir> [LIBS_FILES <file1> ...]]
    [MANIFEST <AndroidManifest.xml> [PROGUARD <rules-file>]]
    [GRADLE <script.gradle>]
)
```

**Arguments:**
* **`TARGET`** *(Required)*: Library target. `ALIAS` targets are accepted, imported targets are rejected.
* **`JAVA_DIR`** *(Optional)*: Java / Kotlin source root, with the package folders inside (`org/example/...`).
* **`AIDL_DIR`** *(Optional)*: AIDL source root, with the package folders inside.
* **`RES_DIR`** *(Optional)*: The library's `res/` folder itself: its files are `<type>[-<qualifiers>]/<file>` (e.g. `values/mylib_strings.xml`, `drawable-hdpi/mylib_icon.png`). Any other path is a `FATAL_ERROR`.
* **`ASSETS_DIR`** *(Optional)*: The library's `assets/` folder.
* **`LIBS_DIR`** *(Optional)*: Directory of prebuilt `.aar` / `.jar` files.
* **`<KIND>_FILES`** *(Optional)*: Paths relative to their `<KIND>_DIR` (absolute paths inside it are accepted). Without them, every matching file is taken: `*.java` and `*.kt` for `JAVA`, `*.aidl` for `AIDL`, every file for `RES` and `ASSETS`, `*.aar` and `*.jar` for `LIBS`. Hidden files (`.DS_Store`, `.gitkeep`, ...) are skipped, and a new file re-runs the configuration.
* **`RES_PREFIX`** *(Optional)*: Makes the library name prefix a checked rule: every resource name of the library starts with `<library>_` (case ignored, `.` counted as `_`, so the style `MyLib.Theme` passes; styleables are class names, `MyLibView`). Names without it are listed in a `FATAL_ERROR`.
* **`MANIFEST`** *(Optional)*: Library `AndroidManifest.xml`. Checked: it needs a `package` attribute unique among the application's libraries, and `<uses-sdk android:minSdkVersion="..."/>`. Without it, the manifest merger assumes API 1 and adds legacy storage / phone permissions to the application.
* **`PROGUARD`** *(Optional, needs `MANIFEST`)*: Consumer ProGuard / R8 rules, used when the application builds with minification.
* **`GRADLE`** *(Optional)*: Gradle (Groovy) script applied by the application's `build.gradle` (see below).

Relative directories and files are resolved against `CMAKE_CURRENT_SOURCE_DIR`. At least one of the `*_DIR`, `MANIFEST` and `GRADLE` arguments is required. On any platform but Android the function does nothing, so it may be called without `if(ANDROID)`.

**Manifest and ProGuard rules.** Gradle merges a library manifest and consumer rules only from an AAR (Qt's `build.gradle` adds every AAR in `libs/`). They are packed into `<target>.aar` in `AAndroid/<target>/` of the library's build directory (`AndroidManifest.xml`, `proguard.txt`), which is linked into `libs/`. The AAR is packed again only when one of them changes, and a change re-runs the configuration.

**Gradle scripts.** A library may need things a symlink can't add to the application: remote dependencies (`androidx.*`, Firebase, Google Play Services), repositories, plugins (Kotlin), or `android { }` settings (`buildFeatures { aidl true }`). It provides them in its `GRADLE` script:

```groovy
// MyLib/Android/mylib.gradle
apply plugin: 'kotlin-android'

dependencies {
    implementation 'androidx.appcompat:appcompat:1.7.0'
}

android {
    buildFeatures { aidl true }
}
```

Every package gets a generated `aandroid.gradle` that applies the scripts of all libraries the application links. The application's `build.gradle` applies it with one line at its end:

```groovy
apply from: 'aandroid.gradle'
```

If a library has a `GRADLE` script and `<package>/build.gradle` lacks this line, configuration stops with a `FATAL_ERROR` that says what to add. A package without its own `build.gradle` must first copy Qt's template `build.gradle` into it. `aandroid.gradle` exists even when no library has a script, so the line never breaks the build.

**Kotlin and AIDL.** Qt's `build.gradle` neither applies the Kotlin Android plugin nor enables AIDL (off by default since AGP 8). Linked `.kt` or `.aidl` files are not compiled without them: a `WARNING` is shown when no Gradle file of the package (`build.gradle`, `gradle.properties`, the libraries' scripts) mentions Kotlin or enables AIDL.

**Resource names.** All resources end up in the application's `R` class, so their names must be unique across the application. Two libraries providing the same file path stop with a `FATAL_ERROR`. So does the same resource name in two places, even in differently named files: file names (`drawable/icon.png` → `icon`) and every element of a values file (`<string name="app_name">`). The places checked are two libraries, or a library and the application's own `res/` files. Gradle would stop on these too, but later and without saying who defines them. The error names both owners and suggests the library name prefix:

```
resource string/app_name is defined by both MyApp (.../Android/res) and MyLib (in .../Android):
Gradle's resource merge stops on it. Rename it in MyLib with the library name prefix,
e.g. mylib_app_name, and its uses (R.*.app_name, @*/app_name); the RES_PREFIX option keeps the library prefixed
```

Ids are not checked (an id declared twice is one id), and the same name in `values/` and `values-fr/` of one library is fine. Name values files after the library too (`values/mylib_strings.xml`).

**Cleanup.** Links made by an earlier configuration and no longer provided (a library unlinked, a file removed) are deleted. Only symlinks are ever deleted: a real file at a link's place stops the configuration instead.

**`.gitignore`.** Every link is listed in a block of `<package>/.gitignore` that the module keeps up to date:

```
# own rules
/build/
# >>> AAndroid.cmake: symlinks made by fAndroidAddLibrary, do not edit this block
/aandroid.gradle
/aandroid/
/src/org/example/mylib/MyLibNative.java
/res/values/mylib_strings.xml
# <<< AAndroid.cmake
```

Links are listed one by one rather than whole `src/` or `res/` folders, so the application's own files there stay tracked. The rest of the file is never touched, and the file is written only when the block changes. The block is removed with the last link, and the file too if nothing else is left in it.

**Other rules:**
* `QT_ANDROID_PACKAGE_SOURCE_DIR` may be relative to the application's source directory; a value with generator expressions is skipped.
* Links through conditional generator expressions (e.g. `$<$<CONFIG:Debug>:MyLib>`) are not followed.
* A registered library no application links gets a `WARNING`.

**Example — library side:**
```cmake
qt_add_library(MyLib STATIC ${MYLIB_SOURCES})

fAndroidAddLibrary(
    TARGET MyLib
    JAVA_DIR "Android/java"
    RES_DIR "Android/res"
    RES_PREFIX
    ASSETS_DIR "Android/assets"
    MANIFEST "Android/AndroidManifest.xml"
    PROGUARD "Android/proguard-rules.pro"
    GRADLE "Android/mylib.gradle"
)
```

**Example — application side:**
```cmake
qt_add_executable(MyApp ${MYAPP_SOURCES})
target_link_libraries(MyApp PRIVATE MyLib)

set_target_properties(MyApp PROPERTIES
    QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/Android"
)
```

**Result in `MyApp/Android`** after configuration (`->` marks a symlink):
```
Android/
├── AndroidManifest.xml            the application's own
├── build.gradle                   the application's own, ends with: apply from: 'aandroid.gradle'
├── .gitignore                     AAndroid block kept up to date
├── aandroid.gradle             -> <build>/AAndroid/packages/<key>/aandroid.gradle
├── aandroid/MyLib/mylib.gradle -> MyLib/Android/mylib.gradle
├── assets/...                  -> MyLib/Android/assets/...
├── libs/mylib.aar              -> <build>/MyLib/AAndroid/MyLib/mylib.aar
├── res/values/mylib_strings.xml -> MyLib/Android/res/values/mylib_strings.xml
└── src/org/example/mylib/MyLibNative.java -> MyLib/Android/java/org/example/mylib/MyLibNative.java
```

The `*Handler` functions of `AAndroid.cmake` are internal: call `fAndroidAddLibrary` instead.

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
