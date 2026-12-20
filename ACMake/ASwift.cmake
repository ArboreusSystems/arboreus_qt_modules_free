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
## @fName fAddSwiftLibrary
## @description
##   Adds all given Swift sources into one STATIC library <TARGET>Swift
##   (or NAME), with Qt AUTOMOC/AUTOUIC/AUTORCC off, and links it PUBLIC
##   into TARGET together with Swift runtime search paths and rpaths.
##
## @arg TARGET <target>           Required. Existing target linking the Swift library.
## @arg SOURCES <files...>        Required. Swift source files.
## @arg NAME <name>               Swift library name. Default: <TARGET>Swift.
## @arg SWIFT_VERSION <version>   Swift language version. Default: 5.0.
## @arg FRAMEWORK_DIRS <dirs...>  Framework search paths (-F) for compile and link.
## @arg CXX_INTEROP               Optional. Enables Swift C++ interoperability
##                                (-cxx-interoperability-mode=default).
## @arg INCLUDE_DIRS <dirs...>    Optional. Header search paths (-I) for C++ interoperability.
## @arg OBJC_BRIDGING_HEADER <h>  Optional. Objective-C bridging header for calling
##                                Objective-C(++) wrappers from Swift.
##
## @stdout STATUS message with the created library name
## @exitcode FATAL_ERROR on missing arguments, Swift not enabled,
##           unsupported generator or existing NAME target
## ----------------------------------------

function(fAddSwiftLibrary)

	set(__O_FUNCTION_NAME "fAddSwiftLibrary")


	## ----------------------------------------
	## Checks and defaults

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		"CXX_INTEROP"
		"TARGET;NAME;SWIFT_VERSION;OBJC_BRIDGING_HEADER"
		"SOURCES;FRAMEWORK_DIRS;INCLUDE_DIRS"
	)


	## ----------------------------------------
	## Checks and defaults

	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	if(NOT __IN_TARGET OR NOT TARGET ${__IN_TARGET})
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: TARGET is missing or does not exist")
	endif()
	if(NOT __IN_SOURCES)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: SOURCES is required")
	endif()

	get_property(__O_LANGUAGES GLOBAL PROPERTY ENABLED_LANGUAGES)
	if(NOT "Swift" IN_LIST __O_LANGUAGES)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: call enable_language(Swift) before ${__O_FUNCTION_NAME}()")
	endif()
	if(NOT CMAKE_GENERATOR MATCHES "^(Xcode|Ninja)")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: generator '${CMAKE_GENERATOR}' does not support Swift")
	endif()

	set(__O_NAME ${__IN_TARGET}Swift)
	if(__IN_NAME)
		set(__O_NAME ${__IN_NAME})
	endif()
	if(TARGET ${__O_NAME})
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target '${__O_NAME}' already exists")
	endif()

	set(__O_SWIFT_VERSION 5.0)
	if(__IN_SWIFT_VERSION)
		set(__O_SWIFT_VERSION ${__IN_SWIFT_VERSION})
	endif()


	## ----------------------------------------
	## Swift library

	add_library(${__O_NAME} STATIC ${__IN_SOURCES})

	set_target_properties(${__O_NAME}
		PROPERTIES
			AUTOMOC OFF
			AUTOUIC OFF
			AUTORCC OFF
			Swift_LANGUAGE_VERSION "${__O_SWIFT_VERSION}"
			XCODE_ATTRIBUTE_SWIFT_VERSION "${__O_SWIFT_VERSION}"
	)

	if(__IN_CXX_INTEROP)
		target_compile_options(${__O_NAME} PRIVATE "-cxx-interoperability-mode=default")
	endif()

	if(__IN_INCLUDE_DIRS)
		target_include_directories(${__O_NAME} PRIVATE ${__IN_INCLUDE_DIRS})
	endif()

	if(__IN_OBJC_BRIDGING_HEADER)

		get_filename_component(__O_BRIDGING_HEADER "${__IN_OBJC_BRIDGING_HEADER}"
			ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}"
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

	set(__O_FRAMEWORK_OPTIONS)
	foreach(__O_DIR IN LISTS __IN_FRAMEWORK_DIRS)
		list(APPEND __O_FRAMEWORK_OPTIONS "-F${__O_DIR}")
	endforeach()

	if(__O_FRAMEWORK_OPTIONS)

		target_compile_options(${__O_NAME} PRIVATE ${__O_FRAMEWORK_OPTIONS})
		target_link_options(${__O_NAME} PUBLIC ${__O_FRAMEWORK_OPTIONS})
		set(__O_QUOTED_FW_DIRS)
		foreach(__O_DIR IN LISTS __IN_FRAMEWORK_DIRS)
			list(APPEND __O_QUOTED_FW_DIRS "\"${__O_DIR}\"")
		endforeach()
		list(JOIN __O_QUOTED_FW_DIRS " " __O_XCODE_FRAMEWORK_DIRS)
		set_target_properties(${__O_NAME}
			PROPERTIES
				XCODE_ATTRIBUTE_FRAMEWORK_SEARCH_PATHS "${__O_XCODE_FRAMEWORK_DIRS}"
		)

	endif()

	target_link_libraries(${__IN_TARGET} PUBLIC ${__O_NAME})


	## ----------------------------------------
	## Swift runtime link options

	set(__O_LINK_OPTIONS)

	if(APPLE)

		if(CMAKE_GENERATOR STREQUAL "Xcode")

			set(__O_RUNTIME_SDK "$(SDKROOT)/usr/lib/swift")
			set(__O_RUNTIME_TOOLCHAIN "$(TOOLCHAIN_DIR)/usr/lib/swift/$(PLATFORM_NAME)")

		else()

			set(__O_XCRUN_SDK)
			if(CMAKE_OSX_SYSROOT)
				set(__O_XCRUN_SDK --sdk "${CMAKE_OSX_SYSROOT}")
			endif()
			execute_process(
				COMMAND xcrun ${__O_XCRUN_SDK} --show-sdk-path
				OUTPUT_VARIABLE __O_SDK_PATH
				OUTPUT_STRIP_TRAILING_WHITESPACE
				RESULT_VARIABLE __O_XCRUN_RESULT
			)
			if(NOT __O_XCRUN_RESULT EQUAL 0)
				message(FATAL_ERROR "${__O_FUNCTION_NAME}: cannot resolve SDK path via xcrun")
			endif()

			# e.g. iPhoneSimulator18.0.sdk -> iphonesimulator
			get_filename_component(__O_SDK_NAME "${__O_SDK_PATH}" NAME)
			string(TOLOWER "${__O_SDK_NAME}" __O_SDK_NAME)
			string(REGEX MATCH "^[a-z]+" __O_PLATFORM_NAME "${__O_SDK_NAME}")
			set(__O_SWIFTC "${CMAKE_Swift_COMPILER}")
			if(NOT __O_SWIFTC)
				execute_process(
					COMMAND xcrun ${__O_XCRUN_SDK} --find swiftc
					OUTPUT_VARIABLE __O_SWIFTC
					OUTPUT_STRIP_TRAILING_WHITESPACE
					RESULT_VARIABLE __O_XCRUN_RESULT
				)
				if(NOT __O_XCRUN_RESULT EQUAL 0 OR NOT __O_SWIFTC)
					message(FATAL_ERROR "${__O_FUNCTION_NAME}: cannot find swiftc via xcrun")
				endif()
			endif()
			get_filename_component(__O_SWIFTC_DIR "${__O_SWIFTC}" DIRECTORY)

			set(__O_RUNTIME_SDK "${__O_SDK_PATH}/usr/lib/swift")
			get_filename_component(__O_RUNTIME_TOOLCHAIN
				"${__O_SWIFTC_DIR}/../lib/swift/${__O_PLATFORM_NAME}" ABSOLUTE
			)

		endif()

		if(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
			set(__O_RPATH_FRAMEWORKS "@executable_path/../Frameworks")
		else()
			set(__O_RPATH_FRAMEWORKS "@executable_path/Frameworks")
		endif()

		list(APPEND __O_LINK_OPTIONS
			"-L${__O_RUNTIME_SDK}"
			"-L${__O_RUNTIME_TOOLCHAIN}"
			"-Wl,-rpath,/usr/lib/swift"
			"-Wl,-rpath,${__O_RPATH_FRAMEWORKS}"
		)

	endif()

	# Static libraries pass link options to consumers (as in ARevenueCat),
	# executables / shared libraries need them for their own link step
	get_target_property(__O_TARGET_TYPE ${__IN_TARGET} TYPE)
	set(__O_LINK_SCOPE PUBLIC)
	if(__O_TARGET_TYPE STREQUAL "STATIC_LIBRARY")
		set(__O_LINK_SCOPE INTERFACE)
	endif()

	if(__O_LINK_OPTIONS)
		target_link_options(${__IN_TARGET} ${__O_LINK_SCOPE} ${__O_LINK_OPTIONS})
	endif()

	message(STATUS "Swift library ${__O_NAME} linked into ${__IN_TARGET}")

endfunction()