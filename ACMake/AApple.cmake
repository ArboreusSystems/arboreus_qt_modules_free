include_guard(GLOBAL)


# ----------------------------------------
# @fName fSwiftTest
# @description Print message for testing module availability
# @stdout noreturn
# @stderr noreturn

function(fSwiftTest)

	message(STATUS "ASwift module available")

endfunction()


## ----------------------------------------
## @fName fSwiftExcludeOptions
## @description
##   Keeps options of a target property away from Swift sources: every
##   plain option (no generator expression) matching one of MATCHES, or
##   every plain option when MATCHES is not given, is wrapped in
##   $<$<NOT:$<COMPILE_LANGUAGE:Swift>>:...>. C / C++ / Objective-C
##   sources still get them. Idempotent, options already depending on
##   COMPILE_LANGUAGE are left as they are.
##
## @arg TARGET <target>         Target (imported targets included), or
## @arg DIRECTORY <dir>         Directory (e.g. its COMPILE_DEFINITIONS).
## @arg PROPERTY <property>     Required. E.g. COMPILE_OPTIONS,
##                              INTERFACE_COMPILE_OPTIONS, COMPILE_DEFINITIONS.
## @arg MATCHES <regex...>      Optional. Only options matching one of them.
##
## @stdout noreturn
## @exitcode FATAL_ERROR on missing arguments
## ----------------------------------------

function(fSwiftExcludeOptions)

	set(__O_FUNCTION_NAME "fSwiftExcludeOptions")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"TARGET;DIRECTORY;PROPERTY"
		"MATCHES"
	)

	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	if((NOT __IN_TARGET AND NOT __IN_DIRECTORY) OR NOT __IN_PROPERTY)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: TARGET or DIRECTORY, and PROPERTY are required")
	endif()

	if(__IN_TARGET)
		if(NOT TARGET ${__IN_TARGET})
			return()
		endif()
		get_target_property(__O_ALIASED ${__IN_TARGET} ALIASED_TARGET)
		if(__O_ALIASED)
			set(__IN_TARGET ${__O_ALIASED})
		endif()
		set(__O_SCOPE TARGET ${__IN_TARGET})
	else()
		set(__O_SCOPE DIRECTORY "${__IN_DIRECTORY}")
	endif()

	get_property(__O_VALUES ${__O_SCOPE} PROPERTY ${__IN_PROPERTY})
	if(NOT __O_VALUES)
		return()
	endif()

	set(__O_OUTPUT)
	set(__O_CHANGED FALSE)
	set(__O_DEPTH 0)

	foreach(__I_VALUE IN LISTS __O_VALUES)

		set(__O_WRAP FALSE)

		if(__O_DEPTH GREATER 0 OR __I_VALUE MATCHES "\\$[<]")

			string(REGEX MATCHALL "\\$[<]|>" __O_TOKENS "${__I_VALUE}")
			foreach(__I_TOKEN IN LISTS __O_TOKENS)
				if(__I_TOKEN STREQUAL ">")
					if(__O_DEPTH GREATER 0)
						math(EXPR __O_DEPTH "${__O_DEPTH} - 1")
					endif()
				else()
					math(EXPR __O_DEPTH "${__O_DEPTH} + 1")
				endif()
			endforeach()

		else()

			# Plain option, ">" included
			if(__IN_MATCHES)
				foreach(__I_MATCH IN LISTS __IN_MATCHES)
					if(__I_VALUE MATCHES "${__I_MATCH}")
						set(__O_WRAP TRUE)
						break()
					endif()
				endforeach()
			else()
				set(__O_WRAP TRUE)
			endif()

		endif()

		if(__O_WRAP)
			list(APPEND __O_OUTPUT "$<$<NOT:$<COMPILE_LANGUAGE:Swift>>:${__I_VALUE}>")
			set(__O_CHANGED TRUE)
		else()
			list(APPEND __O_OUTPUT "${__I_VALUE}")
		endif()

	endforeach()

	if(__O_CHANGED)
		set_property(${__O_SCOPE} PROPERTY ${__IN_PROPERTY} "${__O_OUTPUT}")
	endif()

endfunction()


## ----------------------------------------
## @fName fSwiftGuardQt
## @description
##   Qt framework builds (iOS, macOS) add "SHELL:-idirafter <Qt>/include"
##   to Qt6::Platform for every language: swiftc rejects it
##   ("Driver threw unknown argument: '-idirafter'") in every Swift target
##   linking Qt. Restricts it to non Swift sources, as Qt does for -fPIC.
##   Called by fAddSwiftLibrary right away and again at the end of the top
##   level configuration. Requires find_package(Qt6) in the top level
##   CMakeLists.txt: Qt imported targets are per directory otherwise, and
##   directories finding Qt themselves get their own unguarded copy.
##
## @stdout noreturn
## ----------------------------------------

function(fSwiftGuardQt)

	foreach(__I_TARGET IN ITEMS Qt6::Platform Qt::Platform)
		fSwiftExcludeOptions(
			TARGET ${__I_TARGET}
			PROPERTY INTERFACE_COMPILE_OPTIONS
			MATCHES "-idirafter"
		)
	endforeach()

endfunction()


## ----------------------------------------
## @fName fAddSwiftLibrary
## @description
##   Adds all given Swift sources into one STATIC library <TARGET>Swift
##   (or NAME), with Qt AUTOMOC/AUTOUIC/AUTORCC off, and links it into
##   TARGET together with Swift runtime search paths and rpaths.
##
##   Apple platforms only (macOS, iOS, iOS Simulator, Mac Catalyst):
##   FATAL_ERROR elsewhere.
##
##   Handles by itself:
##    - enables Swift (after checking a compiler exists) in the calling
##      directory when it has no Swift rules, even when another directory
##      already enabled it (Swift rules are per directory). C / C++ targets
##      of parent directories link the library without Swift enabled there;
##      a parent directory with its own Swift sources enables Swift itself
##    - generator check (Swift: Xcode, Ninja, Ninja Multi-Config)
##    - relative source paths, missing sources, non .swift sources
##    - ALIAS TARGET, any target type (static, shared, module, object,
##      executable, interface)
##    - repeated calls for the same TARGET / NAME (no-op)
##    - directory compile options (add_compile_options) and, outside Xcode,
##      compile definitions with values (add_compile_definitions(A=1)),
##      both rejected by swiftc, kept away from the Swift library
##    - Qt -idirafter option, kept away from every Swift target
##    - Swift runtime link options on Apple (Xcode and Ninja, Mac Catalyst
##      detected from a *-apple-ios*-macabi target in CMAKE_<LANG>_FLAGS /
##      CMAKE_<LANG>_COMPILER_TARGET outside Xcode),
##      only when the final link is not done by swiftc (which adds the
##      runtime itself and rejects raw -Wl, options)
##    - SWIFT_VERSION as swiftc (5) and Xcode (5.0) expect it
##
##   Must be called at file scope (a CMakeLists.txt or an include()d file,
##   not from inside a function), as enable_language() requires, unless
##   the calling directory already enabled Swift.
##
## @arg TARGET <target>           Required. Existing target linking the Swift library.
## @arg SOURCES <files...>        Required. Swift source files
##                                (absolute, or relative to CMAKE_CURRENT_SOURCE_DIR).
## @arg NAME <name>               Swift library name. Default: <TARGET>Swift.
## @arg SWIFT_VERSION <version>   Swift language version (4, 4.2, 5, 6; 5.0 / 6.0
##                                accepted too). Default: 5.
## @arg FRAMEWORK_DIRS <dirs...>  Framework search paths (-F) for compile and link.
## @arg CXX_INTEROP               Optional. Enables Swift C++ interoperability
##                                (-cxx-interoperability-mode=default).
## @arg INCLUDE_DIRS <dirs...>    Optional. Header search paths (-I) for C++ interoperability.
## @arg OBJC_BRIDGING_HEADER <h>  Optional. Objective-C bridging header for calling
##                                Objective-C(++) wrappers from Swift.
##
## @stdout STATUS message with the created library name
## @exitcode FATAL_ERROR on non Apple platforms, missing arguments or sources, no Swift compiler,
##           unsupported generator, imported TARGET or NAME used by
##           another target
## ----------------------------------------

macro(fAddSwiftLibrary)

	# A macro, so enable_language() runs at the caller's file scope
	if(NOT APPLE)
		message(FATAL_ERROR
			"fAddSwiftLibrary: Apple platforms only (macOS, iOS, Mac Catalyst), "
			"not '${CMAKE_SYSTEM_NAME}'"
		)
	endif()
	if(NOT CMAKE_GENERATOR MATCHES "^(Xcode|Ninja)")
		message(FATAL_ERROR
			"fAddSwiftLibrary: generator '${CMAKE_GENERATOR}' can't build Swift, "
			"use Xcode, Ninja or Ninja Multi-Config"
		)
	endif()

	# Swift build rules are per directory: enabled elsewhere (global
	# ENABLED_LANGUAGES) is not enough for this directory
	if(NOT CMAKE_Swift_COMPILE_OBJECT)
		get_property(__A_SWIFT_LANGUAGES GLOBAL PROPERTY ENABLED_LANGUAGES)
		if(NOT "Swift" IN_LIST __A_SWIFT_LANGUAGES)
			include(CheckLanguage)
			check_language(Swift)
			if(NOT CMAKE_Swift_COMPILER)
				message(FATAL_ERROR
					"fAddSwiftLibrary: no Swift compiler found "
					"(install Xcode / a Swift toolchain or set CMAKE_Swift_COMPILER)"
				)
			endif()
		endif()
		unset(__A_SWIFT_LANGUAGES)
		enable_language(Swift)
	endif()

	fAddSwiftLibraryHandler(${ARGV})

endmacro()


## ----------------------------------------
## @fName fAddSwiftLibraryHandler
## @description
##   Internal: the body of fAddSwiftLibrary, call fAddSwiftLibrary instead.
##   fAddSwiftLibrary is a macro so enable_language(Swift) runs at the
##   caller's file scope; it checks the platform and generator, enables
##   Swift and forwards all its arguments here. Kept as a function, so
##   its variables stay local and return() leaves only this call.
##
##   Steps:
##    - parses and checks the arguments, resolves an ALIAS TARGET,
##      rejects an imported TARGET
##    - chooses the library name (NAME or <TARGET>Swift); a library
##      already made for the same TARGET is a no-op, one owned by another
##      target is an error
##    - converts SWIFT_VERSION for swiftc (5) and Xcode (5.0)
##    - makes source paths absolute, checks they exist and end in .swift
##    - creates the STATIC library and sets its properties (Swift module
##      name and version, Xcode attributes, Qt AUTOMOC/AUTOUIC/AUTORCC off)
##    - keeps directory compile options and, outside Xcode, definitions
##      with values away from Swift sources
##    - applies CXX_INTEROP, INCLUDE_DIRS, OBJC_BRIDGING_HEADER and
##      FRAMEWORK_DIRS
##    - works out the Swift runtime library paths and rpaths for Xcode,
##      macOS, iOS, iOS Simulator and Mac Catalyst
##    - links the library into TARGET, and adds the runtime link options
##      only when TARGET is not linked by swiftc
##    - restricts Qt's -idirafter now, and schedules it again once at the
##      end of the top level configuration
##
## @arg Same as fAddSwiftLibrary.
##
## @stdout STATUS message with the created library name
## @exitcode FATAL_ERROR on missing arguments or sources, imported TARGET,
##           invalid SWIFT_VERSION, missing bridging header, unresolvable
##           SDK path or NAME used by another target
## ----------------------------------------

function(fAddSwiftLibraryHandler)

	set(__O_FUNCTION_NAME "fAddSwiftLibrary")


	## ----------------------------------------
	## Arguments

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		"CXX_INTEROP"
		"TARGET;NAME;SWIFT_VERSION;OBJC_BRIDGING_HEADER"
		"SOURCES;FRAMEWORK_DIRS;INCLUDE_DIRS"
	)

	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	if(NOT __IN_TARGET)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: TARGET is required")
	endif()
	if(NOT TARGET ${__IN_TARGET})
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target '${__IN_TARGET}' does not exist")
	endif()
	if(NOT __IN_SOURCES)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: SOURCES is required")
	endif()


	## ----------------------------------------
	## Target

	set(__O_TARGET ${__IN_TARGET})
	get_target_property(__O_ALIASED ${__O_TARGET} ALIASED_TARGET)
	if(__O_ALIASED)
		set(__O_TARGET ${__O_ALIASED})
	endif()

	get_target_property(__O_IMPORTED ${__O_TARGET} IMPORTED)
	if(__O_IMPORTED)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target '${__IN_TARGET}' is imported, can't link into it")
	endif()

	get_target_property(__O_TARGET_TYPE ${__O_TARGET} TYPE)

	string(MAKE_C_IDENTIFIER "${__O_TARGET}" __O_TARGET_ID)
	set(__O_NAME ${__O_TARGET_ID}Swift)
	if(__IN_NAME)
		set(__O_NAME ${__IN_NAME})
	endif()

	if(TARGET ${__O_NAME})
		get_target_property(__O_OWNER ${__O_NAME} _A_SWIFT_LIBRARY_OWNER)
		if(__O_OWNER STREQUAL __O_TARGET)
			message(STATUS "Swift library ${__O_NAME} already linked into ${__O_TARGET}")
			return()
		endif()
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target '${__O_NAME}' already exists, pass another NAME")
	endif()

	# swiftc takes -swift-version 4, 4.2, 5 or 6 ("5.0" is rejected),
	# Xcode takes SWIFT_VERSION 4.0, 4.2, 5.0 or 6.0
	set(__O_SWIFT_VERSION 5)
	if(__IN_SWIFT_VERSION)
		set(__O_SWIFT_VERSION ${__IN_SWIFT_VERSION})
	endif()
	if(NOT __O_SWIFT_VERSION MATCHES "^[0-9]+(\\.[0-9]+)?$")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: invalid SWIFT_VERSION: ${__O_SWIFT_VERSION}")
	endif()
	string(REGEX REPLACE "\\.0$" "" __O_SWIFT_VERSION "${__O_SWIFT_VERSION}")
	set(__O_SWIFT_VERSION_XCODE "${__O_SWIFT_VERSION}")
	if(NOT __O_SWIFT_VERSION_XCODE MATCHES "\\.")
		set(__O_SWIFT_VERSION_XCODE "${__O_SWIFT_VERSION_XCODE}.0")
	endif()


	## ----------------------------------------
	## Sources

	set(__O_SOURCES)
	foreach(__I_SOURCE IN LISTS __IN_SOURCES)
		cmake_path(ABSOLUTE_PATH __I_SOURCE BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
			NORMALIZE OUTPUT_VARIABLE __O_SOURCE
		)
		if(NOT EXISTS "${__O_SOURCE}")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: source not found: ${__O_SOURCE}")
		endif()
		if(NOT __O_SOURCE MATCHES "\\.swift$")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: not a Swift source: ${__O_SOURCE}")
		endif()
		list(APPEND __O_SOURCES "${__O_SOURCE}")
	endforeach()
	list(REMOVE_DUPLICATES __O_SOURCES)


	## ----------------------------------------
	## Swift library

	add_library(${__O_NAME} STATIC ${__O_SOURCES})

	set_target_properties(${__O_NAME}
		PROPERTIES
			_A_SWIFT_LIBRARY_OWNER "${__O_TARGET}"
			AUTOMOC OFF
			AUTOUIC OFF
			AUTORCC OFF
			POSITION_INDEPENDENT_CODE ON
			Swift_MODULE_NAME "${__O_NAME}"
			Swift_LANGUAGE_VERSION "${__O_SWIFT_VERSION}"
			XCODE_ATTRIBUTE_SWIFT_VERSION "${__O_SWIFT_VERSION_XCODE}"
			XCODE_ATTRIBUTE_SWIFT_INSTALL_OBJC_HEADER "NO"
	)

	# Directory compile options (add_compile_options) are copied into new
	# targets: swiftc rejects C / C++ flags. Directory definitions with
	# values (add_compile_definitions(A=1)) have no meaning in Swift (warning
	# for every source): kept for C / C++ only (Xcode filters them itself)
	fSwiftExcludeOptions(TARGET ${__O_NAME} PROPERTY COMPILE_OPTIONS)
	if(NOT CMAKE_GENERATOR STREQUAL "Xcode")
		fSwiftExcludeOptions(TARGET ${__O_NAME} PROPERTY COMPILE_DEFINITIONS MATCHES "=")
		fSwiftExcludeOptions(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" PROPERTY COMPILE_DEFINITIONS MATCHES "=")
	endif()

	if(__IN_CXX_INTEROP)
		target_compile_options(${__O_NAME} PRIVATE "$<$<COMPILE_LANGUAGE:Swift>:-cxx-interoperability-mode=default>")
	endif()

	if(__IN_INCLUDE_DIRS)
		target_include_directories(${__O_NAME} PRIVATE ${__IN_INCLUDE_DIRS})
	endif()

	if(__IN_OBJC_BRIDGING_HEADER)

		cmake_path(ABSOLUTE_PATH __IN_OBJC_BRIDGING_HEADER BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
			NORMALIZE OUTPUT_VARIABLE __O_BRIDGING_HEADER
		)
		if(NOT EXISTS "${__O_BRIDGING_HEADER}")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: bridging header not found: ${__O_BRIDGING_HEADER}")
		endif()

		if(CMAKE_GENERATOR STREQUAL "Xcode")
			set_target_properties(${__O_NAME}
				PROPERTIES
					XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${__O_BRIDGING_HEADER}"
			)
		else()
			target_compile_options(${__O_NAME}
				PRIVATE "SHELL:-import-objc-header \"${__O_BRIDGING_HEADER}\""
			)
		endif()

	endif()

	if(__IN_FRAMEWORK_DIRS)

		set(__O_FRAMEWORK_OPTIONS)
		set(__O_QUOTED_FW_DIRS)
		foreach(__I_DIR IN LISTS __IN_FRAMEWORK_DIRS)
			list(APPEND __O_FRAMEWORK_OPTIONS "-F${__I_DIR}")
			list(APPEND __O_QUOTED_FW_DIRS "\"${__I_DIR}\"")
		endforeach()
		list(JOIN __O_QUOTED_FW_DIRS " " __O_XCODE_FRAMEWORK_DIRS)

		target_compile_options(${__O_NAME} PRIVATE ${__O_FRAMEWORK_OPTIONS})
		target_link_options(${__O_NAME} INTERFACE ${__O_FRAMEWORK_OPTIONS})
		set_target_properties(${__O_NAME}
			PROPERTIES
				XCODE_ATTRIBUTE_FRAMEWORK_SEARCH_PATHS "$(inherited) ${__O_XCODE_FRAMEWORK_DIRS}"
		)

	endif()


	## ----------------------------------------
	## Swift runtime link options

	set(__O_LINK_OPTIONS)

	if(APPLE)

		if(CMAKE_GENERATOR STREQUAL "Xcode")

			set(__O_RUNTIME_DIRS
				"$(SDKROOT)/usr/lib/swift"
				"$(TOOLCHAIN_DIR)/usr/lib/swift/$(PLATFORM_NAME)"
			)

		else()

			set(__O_XCRUN_SDK)
			if(CMAKE_OSX_SYSROOT)
				set(__O_XCRUN_SDK "--sdk" "${CMAKE_OSX_SYSROOT}")
			elseif(CMAKE_SYSTEM_NAME STREQUAL "iOS")
				set(__O_XCRUN_SDK "--sdk" "iphoneos")
			else()
				set(__O_XCRUN_SDK "--sdk" "macosx")
			endif()

			execute_process(
				COMMAND xcrun ${__O_XCRUN_SDK} --show-sdk-path
				OUTPUT_VARIABLE __O_SDK_PATH
				OUTPUT_STRIP_TRAILING_WHITESPACE
				RESULT_VARIABLE __O_XCRUN_RESULT
				ERROR_QUIET
			)

			if(NOT __O_XCRUN_RESULT EQUAL 0 OR NOT __O_SDK_PATH)
				if(CMAKE_OSX_SYSROOT AND IS_DIRECTORY "${CMAKE_OSX_SYSROOT}")
					set(__O_SDK_PATH "${CMAKE_OSX_SYSROOT}")
				else()
					message(FATAL_ERROR "${__O_FUNCTION_NAME}: can't resolve SDK path via xcrun")
				endif()
			endif()

			# e.g. iPhoneSimulator26.4.sdk -> iphonesimulator
			get_filename_component(__O_SDK_NAME "${__O_SDK_PATH}" NAME)
			string(TOLOWER "${__O_SDK_NAME}" __O_SDK_NAME)
			string(REGEX MATCH "^[a-z]+" __O_PLATFORM_NAME "${__O_SDK_NAME}")

			# Mac Catalyst: macOS SDK (CMAKE_OSX_SYSROOT macosx) but an
			# *-apple-ios*-macabi target, its Swift runtime lives in
			# <SDK>/System/iOSSupport/usr/lib/swift and <toolchain>/lib/swift/maccatalyst
			set(__O_CATALYST FALSE)
			if(__O_PLATFORM_NAME STREQUAL "macosx")
				foreach(__I_LANG IN ITEMS Swift C CXX OBJC OBJCXX)
					if("${CMAKE_${__I_LANG}_COMPILER_TARGET} ${CMAKE_${__I_LANG}_FLAGS}" MATCHES "-apple-ios[0-9.]*-macabi")
						set(__O_CATALYST TRUE)
						break()
					endif()
				endforeach()
			endif()

			set(__O_RUNTIME_DIRS)
			if(__O_CATALYST)
				set(__O_PLATFORM_NAME "maccatalyst")
				list(APPEND __O_RUNTIME_DIRS "${__O_SDK_PATH}/System/iOSSupport/usr/lib/swift")
			endif()
			list(APPEND __O_RUNTIME_DIRS "${__O_SDK_PATH}/usr/lib/swift")

			get_filename_component(__O_SWIFTC_DIR "${CMAKE_Swift_COMPILER}" DIRECTORY)
			get_filename_component(__O_RUNTIME_TOOLCHAIN
				"${__O_SWIFTC_DIR}/../lib/swift/${__O_PLATFORM_NAME}" ABSOLUTE
			)
			if(NOT IS_DIRECTORY "${__O_RUNTIME_TOOLCHAIN}")
				message(WARNING
					"${__O_FUNCTION_NAME}: Swift toolchain runtime directory not found: "
					"${__O_RUNTIME_TOOLCHAIN}"
				)
			endif()
			list(APPEND __O_RUNTIME_DIRS "${__O_RUNTIME_TOOLCHAIN}")

		endif()

		if(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
			set(__O_RPATH_FRAMEWORKS "@executable_path/../Frameworks")
		else()
			set(__O_RPATH_FRAMEWORKS "@executable_path/Frameworks")
		endif()

		foreach(__I_DIR IN LISTS __O_RUNTIME_DIRS)
			list(APPEND __O_LINK_OPTIONS "-L${__I_DIR}")
		endforeach()
		list(APPEND __O_LINK_OPTIONS
			"-Wl,-rpath,/usr/lib/swift"
			"-Wl,-rpath,${__O_RPATH_FRAMEWORKS}"
		)

	endif()


	## ----------------------------------------
	## Linking into TARGET

	# Static and interface targets pass the Swift library and link options
	# to their consumers, executables / shared libraries need them for their
	# own link step
	if(__O_TARGET_TYPE STREQUAL "INTERFACE_LIBRARY")
		set(__O_SCOPE_LIBRARY INTERFACE)
		set(__O_SCOPE_OPTIONS INTERFACE)
	elseif(__O_TARGET_TYPE STREQUAL "STATIC_LIBRARY" OR __O_TARGET_TYPE STREQUAL "OBJECT_LIBRARY")
		set(__O_SCOPE_LIBRARY PUBLIC)
		set(__O_SCOPE_OPTIONS INTERFACE)
	else()
		set(__O_SCOPE_LIBRARY PRIVATE)
		set(__O_SCOPE_OPTIONS PRIVATE)
	endif()

	target_link_libraries(${__O_TARGET} ${__O_SCOPE_LIBRARY} ${__O_NAME})

	# Runtime options only when a non Swift driver links: when the final
	# target is linked by swiftc (it holds Swift sources, or Swift is the
	# linker language), swiftc adds the runtime itself and rejects the
	# raw "-Wl," options
	foreach(__I_ITEM IN LISTS __O_LINK_OPTIONS)
		target_link_options(${__O_TARGET} ${__O_SCOPE_OPTIONS}
			"$<$<NOT:$<LINK_LANGUAGE:Swift>>:${__I_ITEM}>"
		)
	endforeach()


	## ----------------------------------------
	## Qt -idirafter, now and at the end of the top level configuration

	fSwiftGuardQt()

	get_property(__O_DEFERRED GLOBAL PROPERTY _A_SWIFT_GUARD_QT_DEFERRED)
	if(NOT __O_DEFERRED)
		set_property(GLOBAL PROPERTY _A_SWIFT_GUARD_QT_DEFERRED TRUE)
		cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL fSwiftGuardQt)
	endif()

	message(STATUS "Swift library ${__O_NAME} linked into ${__O_TARGET}")

endfunction()
