## ----------------------------------------
## AShareExtension: iOS Share Extension of every application linking AShare
##
## No settings. At the end of the top level configuration every application
## linking AShare, directly or through other libraries, gets its own extension
## <application>AShareExtension. Everything is taken from the application
## target: bundle id, name, version, team, Info.plist and entitlements.

set(A_NAME_TARGET AShareExtension)
set(A_PREFIX A_${A_NAME_TARGET})

if(NOT CMAKE_GENERATOR STREQUAL "Xcode")
	message(FATAL_ERROR "${A_NAME_TARGET}: iOS Share Extension requires the Xcode CMake generator (-G Xcode)")
endif()

# Read by the functions deferred to the top level scope
set_property(GLOBAL PROPERTY A_ASHARE_EXTENSION_TARGET ${A_NAME_TARGET})


## ----------------------------------------
## Swift part and link options, common for the extensions of all applications

add_library(${A_NAME_TARGET} INTERFACE)

target_sources(${A_NAME_TARGET}
	PRIVATE
		ashareextension.cpp
		Info.plist.in
		AShare.entitlements.in
)

fAddSwiftLibrary(
	TARGET ${A_NAME_TARGET}
	SOURCES ashareextension.swift asharekeychain.swift
)

# Ensure extension Swift sources are compiled with -application-extension
# and extension-API-only checking (including any helper target created by fAddSwiftLibrary)
target_compile_options(${A_NAME_TARGET}
	INTERFACE
		$<$<COMPILE_LANGUAGE:Swift>:-application-extension>
)
get_target_property(__O_EXT_LIBS ${A_NAME_TARGET} INTERFACE_LINK_LIBRARIES)
if(__O_EXT_LIBS)
	foreach(__I_LIB IN LISTS __O_EXT_LIBS)
		if(TARGET "${__I_LIB}")
			get_target_property(__O_LIB_TYPE "${__I_LIB}" TYPE)
			if(NOT __O_LIB_TYPE STREQUAL "INTERFACE_LIBRARY")
				set_target_properties(${__I_LIB}
					PROPERTIES XCODE_ATTRIBUTE_APPLICATION_EXTENSION_API_ONLY YES
				)
				target_compile_options(${__I_LIB}
					PRIVATE $<$<COMPILE_LANGUAGE:Swift>:-application-extension>
				)
			endif()
		endif()
	endforeach()
endif()

target_link_libraries(${A_NAME_TARGET}
	INTERFACE
		"-framework Foundation"
		"-framework UIKit"
		"-framework Security"
)

# An extension has no main(). The controller is used by name only
# (Info.plist): -ObjC keeps it in the link
target_link_options(${A_NAME_TARGET} INTERFACE "SHELL:-e _NSExtensionMain" "-ObjC")

# Xcode embeds an extension only from the project of the application: one
# project for all project() calls, unless the top level project has decided
if(NOT DEFINED CMAKE_XCODE_GENERATE_TOP_LEVEL_PROJECT_ONLY)
	set(CMAKE_XCODE_GENERATE_TOP_LEVEL_PROJECT_ONLY ON CACHE BOOL "Required by ${A_NAME_TARGET}")
endif()


## ----------------------------------------
## @fName fAShareExtensionTargets
## @description Every buildsystem target of a directory tree.
##
## @arg DIRECTORY <dir>          Required. Root of the directory tree.
## @arg OUT_TARGETS <var>        Required. Receives the target list.
## ----------------------------------------

function(fAShareExtensionTargets)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "DIRECTORY;OUT_TARGETS" "")

	get_property(__O_TARGETS DIRECTORY "${__IN_DIRECTORY}" PROPERTY BUILDSYSTEM_TARGETS)
	get_property(__O_SUBDIRECTORIES DIRECTORY "${__IN_DIRECTORY}" PROPERTY SUBDIRECTORIES)
	foreach(__I_DIRECTORY IN LISTS __O_SUBDIRECTORIES)
		fAShareExtensionTargets(DIRECTORY "${__I_DIRECTORY}" OUT_TARGETS __O_SUBTARGETS)
		list(APPEND __O_TARGETS ${__O_SUBTARGETS})
	endforeach()

	set(${__IN_OUT_TARGETS} "${__O_TARGETS}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAShareExtensionIsLinked
## @description
##   Checks that TARGET links LIBRARY, directly or through other targets
##   (ALIAS resolved, LIBRARY included). Targets inside generator expressions
##   count as linked, e.g. $<$<CONFIG:Debug>:AShare>, except the ones under a
##   PLATFORM_ID condition of another platform.
##
## @arg TARGET <target>          Required. Target to start from.
## @arg LIBRARY <target>         Required. Library to find.
## @arg OUT_RESULT <var>         Required. Receives TRUE or FALSE.
## ----------------------------------------

function(fAShareExtensionIsLinked)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "TARGET;LIBRARY;OUT_RESULT" "")

	if(TARGET "${__IN_LIBRARY}")
		get_target_property(__O_ALIASED "${__IN_LIBRARY}" ALIASED_TARGET)
		if(__O_ALIASED)
			set(__IN_LIBRARY "${__O_ALIASED}")
		endif()
	endif()

	set(__O_QUEUE ${__IN_TARGET})
	set(__O_SEEN)

	while(__O_QUEUE)

		list(POP_FRONT __O_QUEUE __O_CURRENT)
		if(NOT TARGET "${__O_CURRENT}")
			continue()
		endif()
		get_target_property(__O_ALIASED "${__O_CURRENT}" ALIASED_TARGET)
		if(__O_ALIASED)
			set(__O_CURRENT "${__O_ALIASED}")
		endif()
		if(__O_CURRENT IN_LIST __O_SEEN)
			continue()
		endif()
		list(APPEND __O_SEEN "${__O_CURRENT}")

		foreach(__I_PROPERTY IN ITEMS LINK_LIBRARIES INTERFACE_LINK_LIBRARIES)
			get_target_property(__O_ITEMS "${__O_CURRENT}" ${__I_PROPERTY})
			if(NOT __O_ITEMS)
				continue()
			endif()
			foreach(__I_ITEM IN LISTS __O_ITEMS)
				# Directory markers
				if(__I_ITEM MATCHES "^::@")
					continue()
				endif()
				if(NOT __I_ITEM MATCHES "[$]<")
					# The end of an expression with a list: "$<...:A;B>"
					string(REGEX REPLACE ">+$" "" __I_ITEM "${__I_ITEM}")
					list(APPEND __O_QUEUE "${__I_ITEM}")
					continue()
				endif()

				# Platform is known now: PLATFORM_ID and its NOT become 0 or 1
				while(__I_ITEM MATCHES "[$]<PLATFORM_ID:([^<>]*)>")
					set(__O_EXPRESSION "${CMAKE_MATCH_0}")
					string(REPLACE "," ";" __O_PLATFORMS "${CMAKE_MATCH_1}")
					set(__O_VALUE 0)
					if(CMAKE_SYSTEM_NAME IN_LIST __O_PLATFORMS)
						set(__O_VALUE 1)
					endif()
					string(REPLACE "${__O_EXPRESSION}" "${__O_VALUE}" __I_ITEM "${__I_ITEM}")
				endwhile()
				string(REPLACE "$<NOT:0>" "1" __I_ITEM "${__I_ITEM}")
				string(REPLACE "$<NOT:1>" "0" __I_ITEM "${__I_ITEM}")
				if(__I_ITEM MATCHES "^[$]<0:")
					continue()
				endif()

				# Every word of the expression, "::" of target names is kept.
				# Words which are not targets are skipped by the queue
				string(REPLACE "::" "\n" __I_ITEM "${__I_ITEM}")
				string(REGEX REPLACE "[$<>:,]+" ";" __O_WORDS "${__I_ITEM}")
				string(REPLACE "\n" "::" __O_WORDS "${__O_WORDS}")
				foreach(__I_WORD IN LISTS __O_WORDS)
					if(NOT __I_WORD STREQUAL "")
						list(APPEND __O_QUEUE "${__I_WORD}")
					endif()
				endforeach()
			endforeach()
		endforeach()

	endwhile()

	if(__IN_LIBRARY IN_LIST __O_SEEN)
		set(${__IN_OUT_RESULT} TRUE PARENT_SCOPE)
	else()
		set(${__IN_OUT_RESULT} FALSE PARENT_SCOPE)
	endif()

endfunction()


## ----------------------------------------
## @fName fAShareExtensionPlistMask
## @description
##   The text of a plist with every XML comment replaced by spaces. The length
##   is the same: positions found in it are valid for the original text.
##
## @arg CONTENT <text>           Required. Text of the plist.
## @arg OUT_TEXT <var>           Required. Receives the text.
## ----------------------------------------

function(fAShareExtensionPlistMask)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "CONTENT;OUT_TEXT" "")

	set(__O_TEXT "")
	set(__O_REST "${__IN_CONTENT}")

	string(FIND "${__O_REST}" "<!--" __O_BEGIN)
	while(NOT __O_BEGIN EQUAL -1)

		string(SUBSTRING "${__O_REST}" 0 ${__O_BEGIN} __O_HEAD)
		string(SUBSTRING "${__O_REST}" ${__O_BEGIN} -1 __O_REST)
		string(FIND "${__O_REST}" "-->" __O_LENGTH)
		if(__O_LENGTH EQUAL -1)
			# Not closed: a comment up to the end
			string(LENGTH "${__O_REST}" __O_LENGTH)
		else()
			# Length of -->
			math(EXPR __O_LENGTH "${__O_LENGTH} + 3")
		endif()
		string(SUBSTRING "${__O_REST}" ${__O_LENGTH} -1 __O_REST)
		string(REPEAT " " ${__O_LENGTH} __O_SPACES)
		string(APPEND __O_TEXT "${__O_HEAD}${__O_SPACES}")
		string(FIND "${__O_REST}" "<!--" __O_BEGIN)

	endwhile()

	set(${__IN_OUT_TEXT} "${__O_TEXT}${__O_REST}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAShareExtensionPlistValue
## @description
##   Literal string value of a key in the text of a plist, empty when the key
##   is absent or its value has variables. Comments are ignored.
##
## @arg CONTENT <text>           Required. Text of the plist.
## @arg KEY <key>                Required.
## @arg OUT_VALUE <var>          Required. Receives the value.
## ----------------------------------------

function(fAShareExtensionPlistValue)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "CONTENT;KEY;OUT_VALUE" "")

	fAShareExtensionPlistMask(CONTENT "${__IN_CONTENT}" OUT_TEXT __O_MASK)

	set(__O_VALUE "")
	if(__O_MASK MATCHES "<key>${__IN_KEY}</key>[ \t\r\n]*<string>([^<$]+)</string>")
		string(STRIP "${CMAKE_MATCH_1}" __O_CANDIDATE)
		if(NOT __O_CANDIDATE MATCHES "^@.*@$")
			set(__O_VALUE "${__O_CANDIDATE}")
		endif()
	endif()
	set(${__IN_OUT_VALUE} "${__O_VALUE}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAShareExtensionVersion
## @description
##   One version value of an application, the one its bundle gets: literal in
##   Info.plist, or MACOSX_BUNDLE_* (property, or variable of the directory), or
##   the Xcode build setting (property, or global). The build setting goes
##   before MACOSX_BUNDLE_* when Info.plist refers to it.
##
## @arg APP <target>             Required. Application target.
## @arg PLIST <text>             Required. Text of its Info.plist.
## @arg KEY <key>                Required. Key of Info.plist.
## @arg PROPERTY <name>          Required. MACOSX_BUNDLE_* name.
## @arg SETTING <name>           Required. Xcode build setting.
## @arg OUT_VALUE <var>          Required. Receives the value.
##
## @stdout WARNING when the application has no version
## ----------------------------------------

function(fAShareExtensionVersion)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "APP;PLIST;KEY;PROPERTY;SETTING;OUT_VALUE" "")

	fAShareExtensionPlistValue(CONTENT "${__IN_PLIST}" KEY ${__IN_KEY} OUT_VALUE __O_VALUE)

	# Qt sets MACOSX_BUNDLE_* to $(MARKETING_VERSION) and $(CURRENT_PROJECT_VERSION):
	# not a value, the setting would refer to itself
	get_target_property(__O_BUNDLE ${__IN_APP} ${__IN_PROPERTY})
	if(NOT __O_BUNDLE)
		get_target_property(__O_DIRECTORY ${__IN_APP} SOURCE_DIR)
		get_directory_property(__O_BUNDLE DIRECTORY "${__O_DIRECTORY}" DEFINITION ${__IN_PROPERTY})
	endif()
	if(__O_BUNDLE MATCHES "[$]")
		set(__O_BUNDLE "")
	endif()

	get_target_property(__O_SETTING ${__IN_APP} XCODE_ATTRIBUTE_${__IN_SETTING})
	if(NOT __O_SETTING)
		set(__O_SETTING "${CMAKE_XCODE_ATTRIBUTE_${__IN_SETTING}}")
	endif()

	set(__O_ORDER __O_BUNDLE __O_SETTING)
	fAShareExtensionPlistMask(CONTENT "${__IN_PLIST}" OUT_TEXT __O_MASK)
	if(__O_MASK MATCHES "<key>${__IN_KEY}</key>[ \t\r\n]*<string>[^<]*[$][({]${__IN_SETTING}[)}]")
		set(__O_ORDER __O_SETTING __O_BUNDLE)
	endif()
	foreach(__I_NAME IN LISTS __O_ORDER)
		if("${__O_VALUE}" STREQUAL "" AND NOT "${${__I_NAME}}" STREQUAL "")
			set(__O_VALUE "${${__I_NAME}}")
		endif()
	endforeach()

	if("${__O_VALUE}" STREQUAL "")
		message(WARNING "${A_NAME_TARGET}: ${__IN_APP} has no ${__IN_KEY}, set ${__IN_PROPERTY} of the target")
	endif()
	set(${__IN_OUT_VALUE} "${__O_VALUE}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAShareExtensionPlistAdd
## @description
##   Adds an item to an array in the text of a plist, the array is created
##   when the key is absent. Comments are ignored, the rest of the text is kept.
##
## @arg CONTENT <var>            Required. Variable with the text, changed.
## @arg KEY <key>                Required. Key of the array.
## @arg ITEM <text>              Required. XML of the item.
## @arg LAST                     Option. The item is the last one, arrays inside
##                               the array are allowed. Default: the first one.
## @exitcode FATAL_ERROR when the text is not a plist with a dictionary or the
##           value of the key is not an array
## ----------------------------------------

function(fAShareExtensionPlistAdd)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "LAST" "CONTENT;KEY;ITEM" "")

	# Positions are found in the text without comments, the original is changed:
	# __O_INSERT replaces the text between __O_BEGIN and __O_END
	set(__O_TEXT "${${__IN_CONTENT}}")
	fAShareExtensionPlistMask(CONTENT "${__O_TEXT}" OUT_TEXT __O_MASK)
	set(__O_BEGIN -1)

	string(FIND "${__O_MASK}" "<key>${__IN_KEY}</key>" __O_KEY_INDEX)
	if(__O_KEY_INDEX EQUAL -1)

		# New array before the end of the dictionary of the plist
		set(__O_INSERT "\t<key>${__IN_KEY}</key>\n\t<array>\n\t\t${__IN_ITEM}\n\t</array>\n")
		string(FIND "${__O_MASK}" "</dict>" __O_BEGIN REVERSE)
		set(__O_END ${__O_BEGIN})
		if(__O_BEGIN EQUAL -1 AND __O_MASK MATCHES "<dict[ \t\r\n]*/>")
			set(__O_TAG "${CMAKE_MATCH_0}")
			string(FIND "${__O_MASK}" "${__O_TAG}" __O_BEGIN)
			string(LENGTH "${__O_TAG}" __O_LENGTH)
			math(EXPR __O_END "${__O_BEGIN} + ${__O_LENGTH}")
			set(__O_INSERT "<dict>\n${__O_INSERT}</dict>")
		endif()

	else()

		string(SUBSTRING "${__O_MASK}" ${__O_KEY_INDEX} -1 __O_TAIL)
		if(__O_TAIL MATCHES "^<key>${__IN_KEY}</key>[ \t\r\n]*<array[ \t\r\n]*(/?)>")

			set(__O_TAG "${CMAKE_MATCH_0}")
			set(__O_IS_EMPTY "${CMAKE_MATCH_1}")
			string(LENGTH "${__O_TAG}" __O_LENGTH)
			math(EXPR __O_END "${__O_KEY_INDEX} + ${__O_LENGTH}")

			if(__O_IS_EMPTY)
				# <array/>
				string(FIND "${__O_TAG}" "<array" __O_INDEX)
				math(EXPR __O_BEGIN "${__O_KEY_INDEX} + ${__O_INDEX}")
				set(__O_INSERT "<array>\n\t\t${__IN_ITEM}\n\t</array>")
			elseif(NOT __IN_LAST)
				set(__O_BEGIN ${__O_END})
				set(__O_INSERT "\n\t\t${__IN_ITEM}")
			else()
				# The end of this array: arrays inside are counted
				set(__O_INSERT "\t${__IN_ITEM}\n\t")
				set(__O_POSITION ${__O_END})
				set(__O_DEPTH 1)
				string(SUBSTRING "${__O_MASK}" ${__O_POSITION} -1 __O_TAIL)
				while(__O_DEPTH GREATER 0 AND __O_TAIL MATCHES "<array[ \t\r\n]*/?>|</array>")
					set(__O_TAG "${CMAKE_MATCH_0}")
					string(FIND "${__O_TAIL}" "${__O_TAG}" __O_INDEX)
					math(EXPR __O_POSITION "${__O_POSITION} + ${__O_INDEX}")
					if(__O_TAG STREQUAL "</array>")
						math(EXPR __O_DEPTH "${__O_DEPTH} - 1")
						if(__O_DEPTH EQUAL 0)
							set(__O_BEGIN ${__O_POSITION})
							set(__O_END ${__O_POSITION})
						endif()
					elseif(NOT __O_TAG MATCHES "/>$")
						math(EXPR __O_DEPTH "${__O_DEPTH} + 1")
					endif()
					string(LENGTH "${__O_TAG}" __O_LENGTH)
					math(EXPR __O_POSITION "${__O_POSITION} + ${__O_LENGTH}")
					string(SUBSTRING "${__O_MASK}" ${__O_POSITION} -1 __O_TAIL)
				endwhile()
			endif()

		endif()

	endif()
	if(__O_BEGIN EQUAL -1)
		message(FATAL_ERROR "${A_NAME_TARGET}: can't add ${__IN_KEY} to the plist:\n${__O_TEXT}")
	endif()

	string(SUBSTRING "${__O_TEXT}" 0 ${__O_BEGIN} __O_HEAD)
	string(SUBSTRING "${__O_TEXT}" ${__O_END} -1 __O_TAIL)
	set(${__IN_CONTENT} "${__O_HEAD}${__O_INSERT}${__O_TAIL}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAShareExtensionWrite
## @description
##   Writes a text as it is, no variable is expanded. The file is not touched
##   when it already has this text: no needless build steps.
##
## @arg FILE <file>              Required. Absolute path.
## @arg CONTENT <text>           Required.
## ----------------------------------------

function(fAShareExtensionWrite)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "FILE;CONTENT" "")

	if(EXISTS "${__IN_FILE}")
		file(READ "${__IN_FILE}" __O_OLD)
		if("${__O_OLD}" STREQUAL "${__IN_CONTENT}")
			return()
		endif()
	endif()
	file(WRITE "${__IN_FILE}" "${__IN_CONTENT}")

endfunction()


## ----------------------------------------
## @fName fAShareExtensionAdd
## @description
##   Creates the extension of one application and embeds it. The application
##   gets copies of its Info.plist with the URL scheme ashare.<bundle id> and
##   the key AShareAppIdentifierPrefix, and of its entitlements with the
##   keychain access group <bundle id>.ashare; its own files are not changed.
##
## @arg APP <target>             Required. Application target.
##
## @stdout STATUS message
## @exitcode FATAL_ERROR when the application has no bundle id, Info.plist or
##           entitlements file it refers to
## ----------------------------------------

function(fAShareExtensionAdd)

	cmake_parse_arguments(PARSE_ARGV 0 __IN "" "APP" "")

	get_target_property(__O_SOURCE_DIR ${A_NAME_TARGET} SOURCE_DIR)
	get_target_property(__O_BINARY_DIR ${A_NAME_TARGET} BINARY_DIR)
	get_target_property(__O_APP_DIR ${__IN_APP} SOURCE_DIR)
	set(__O_EXTENSION "${__IN_APP}AShareExtension")
	set(__O_OUT "${__O_BINARY_DIR}/${__IN_APP}")

	# Info.plist of the application, Qt sets its default one
	get_target_property(__O_FILE ${__IN_APP} MACOSX_BUNDLE_INFO_PLIST)
	if(NOT __O_FILE)
		message(FATAL_ERROR "${A_NAME_TARGET}: ${__IN_APP} has no MACOSX_BUNDLE_INFO_PLIST")
	endif()
	cmake_path(ABSOLUTE_PATH __O_FILE BASE_DIRECTORY "${__O_APP_DIR}" NORMALIZE)
	if(NOT EXISTS "${__O_FILE}")
		message(FATAL_ERROR "${A_NAME_TARGET}: Info.plist of ${__IN_APP} not found: ${__O_FILE}")
	endif()
	set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${__O_FILE}")
	file(READ "${__O_FILE}" __O_PLIST)

	# Bundle id: literal in Info.plist, or a property, or a global setting
	fAShareExtensionPlistValue(CONTENT "${__O_PLIST}" KEY CFBundleIdentifier OUT_VALUE A_ASHARE_BUNDLE_ID)
	foreach(__I_PROPERTY IN ITEMS XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER MACOSX_BUNDLE_GUI_IDENTIFIER)
		if(NOT A_ASHARE_BUNDLE_ID)
			get_target_property(__O_VALUE ${__IN_APP} ${__I_PROPERTY})
			if(NOT __O_VALUE)
				set(__O_VALUE "${CMAKE_${__I_PROPERTY}}")
			endif()
			if(__O_VALUE AND NOT __O_VALUE MATCHES "[$]")
				set(A_ASHARE_BUNDLE_ID "${__O_VALUE}")
			endif()
		endif()
	endforeach()
	if(NOT A_ASHARE_BUNDLE_ID)
		message(FATAL_ERROR
			"${A_NAME_TARGET}: ${__IN_APP} has no bundle id, set MACOSX_BUNDLE_GUI_IDENTIFIER of the target"
		)
	endif()

	# Name in the share sheet
	fAShareExtensionPlistValue(CONTENT "${__O_PLIST}" KEY CFBundleDisplayName OUT_VALUE A_ASHARE_DISPLAY_NAME)
	if(NOT A_ASHARE_DISPLAY_NAME)
		get_target_property(A_ASHARE_DISPLAY_NAME ${__IN_APP} MACOSX_BUNDLE_BUNDLE_NAME)
		if(NOT A_ASHARE_DISPLAY_NAME OR A_ASHARE_DISPLAY_NAME MATCHES "[$]")
			set(A_ASHARE_DISPLAY_NAME "${__IN_APP}")
		endif()
	endif()

	# Extension
	configure_file("${__O_SOURCE_DIR}/Info.plist.in" "${__O_OUT}/Extension-Info.plist.in" @ONLY)
	configure_file("${__O_SOURCE_DIR}/AShare.entitlements.in" "${__O_OUT}/Extension.entitlements" @ONLY)

	add_executable(${__O_EXTENSION} MACOSX_BUNDLE "${__O_SOURCE_DIR}/ashareextension.cpp")
	target_link_libraries(${__O_EXTENSION} PRIVATE ${A_NAME_TARGET})
	set_target_properties(${__O_EXTENSION}
		PROPERTIES
			AUTOMOC OFF
			AUTOUIC OFF
			AUTORCC OFF
			LINKER_LANGUAGE CXX
			MACOSX_BUNDLE_INFO_PLIST "${__O_OUT}/Extension-Info.plist.in"
			MACOSX_BUNDLE_GUI_IDENTIFIER "${A_ASHARE_BUNDLE_ID}.${A_NAME_TARGET}"
			XCODE_PRODUCT_TYPE com.apple.product-type.app-extension
			XCODE_ATTRIBUTE_WRAPPER_EXTENSION appex
			XCODE_ATTRIBUTE_APPLICATION_EXTENSION_API_ONLY YES
			XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "${A_ASHARE_BUNDLE_ID}.${A_NAME_TARGET}"
			XCODE_ATTRIBUTE_CODE_SIGN_ENTITLEMENTS "${__O_OUT}/Extension.entitlements"
			XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY "1,2"
			XCODE_ATTRIBUTE_SKIP_INSTALL YES
	)

	# The same signing and devices
	foreach(__I_PROPERTY IN ITEMS
		XCODE_ATTRIBUTE_DEVELOPMENT_TEAM
		XCODE_ATTRIBUTE_CODE_SIGN_STYLE
		XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY
		XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET
	)
		get_target_property(__O_VALUE ${__IN_APP} ${__I_PROPERTY})
		if(__O_VALUE)
			set_target_properties(${__O_EXTENSION} PROPERTIES ${__I_PROPERTY} "${__O_VALUE}")
		endif()
	endforeach()

	# Optional provisioning profile specifier for manual signing in CI
	get_target_property(__O_PROFILE ${__IN_APP} ASHARE_EXTENSION_PROVISIONING_PROFILE_SPECIFIER)
	if(NOT __O_PROFILE AND DEFINED ASHARE_EXTENSION_PROVISIONING_PROFILE_SPECIFIER)
		set(__O_PROFILE "${ASHARE_EXTENSION_PROVISIONING_PROFILE_SPECIFIER}")
	endif()
	if(__O_PROFILE)
		set_target_properties(${__O_EXTENSION}
			PROPERTIES XCODE_ATTRIBUTE_PROVISIONING_PROFILE_SPECIFIER "${__O_PROFILE}"
		)
	endif()

	# The same version (required by the App Store): Info.plist.in refers to the
	# build settings
	fAShareExtensionVersion(
		APP ${__IN_APP}
		PLIST "${__O_PLIST}"
		KEY CFBundleShortVersionString
		PROPERTY MACOSX_BUNDLE_SHORT_VERSION_STRING
		SETTING MARKETING_VERSION
		OUT_VALUE __O_SHORT_VERSION
	)
	fAShareExtensionVersion(
		APP ${__IN_APP}
		PLIST "${__O_PLIST}"
		KEY CFBundleVersion
		PROPERTY MACOSX_BUNDLE_BUNDLE_VERSION
		SETTING CURRENT_PROJECT_VERSION
		OUT_VALUE __O_VERSION
	)
	set_target_properties(${__O_EXTENSION}
		PROPERTIES
			XCODE_ATTRIBUTE_MARKETING_VERSION "${__O_SHORT_VERSION}"
			XCODE_ATTRIBUTE_CURRENT_PROJECT_VERSION "${__O_VERSION}"
	)

	# Application: URL scheme, ashareextension.swift makes the same one
	string(TOLOWER "ashare.${A_ASHARE_BUNDLE_ID}" __O_SCHEME)
	fAShareExtensionPlistMask(CONTENT "${__O_PLIST}" OUT_TEXT __O_MASK)
	string(FIND "${__O_MASK}" "<string>${__O_SCHEME}</string>" __O_INDEX)
	if(__O_INDEX EQUAL -1)
		string(CONCAT __O_ITEM
			"<dict>"
			"\n\t\t\t<key>CFBundleURLName</key>"
			"\n\t\t\t<string>${__O_SCHEME}</string>"
			"\n\t\t\t<key>CFBundleURLSchemes</key>"
			"\n\t\t\t<array>"
			"\n\t\t\t\t<string>${__O_SCHEME}</string>"
			"\n\t\t\t</array>"
			"\n\t\t</dict>"
		)
		fAShareExtensionPlistAdd(CONTENT __O_PLIST KEY CFBundleURLTypes ITEM "${__O_ITEM}")
	endif()

	# Application: team prefix for asharekeychain.swift, Xcode replaces the
	# variable. The end of the dictionary exists: CFBundleURLTypes is in it
	fAShareExtensionPlistMask(CONTENT "${__O_PLIST}" OUT_TEXT __O_MASK)
	string(FIND "${__O_MASK}" "<key>AShareAppIdentifierPrefix</key>" __O_INDEX)
	if(__O_INDEX EQUAL -1)
		string(FIND "${__O_MASK}" "</dict>" __O_INDEX REVERSE)
		string(SUBSTRING "${__O_PLIST}" 0 ${__O_INDEX} __O_HEAD)
		string(SUBSTRING "${__O_PLIST}" ${__O_INDEX} -1 __O_TAIL)
		string(CONCAT __O_PLIST
			"${__O_HEAD}"
			"\t<key>AShareAppIdentifierPrefix</key>\n"
			"\t<string>$(AppIdentifierPrefix)</string>\n"
			"${__O_TAIL}"
		)
	endif()

	fAShareExtensionWrite(FILE "${__O_OUT}/App-Info.plist.in" CONTENT "${__O_PLIST}")
	set_target_properties(${__IN_APP} PROPERTIES MACOSX_BUNDLE_INFO_PLIST "${__O_OUT}/App-Info.plist.in")

	# Application: keychain access group. Its own group stays the first one,
	# keychain items of the application are not visible to the extension
	set(__O_ENTITLEMENTS "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<plist version=\"1.0\">\n<dict>\n</dict>\n</plist>\n")
	get_target_property(__O_FILE ${__IN_APP} XCODE_ATTRIBUTE_CODE_SIGN_ENTITLEMENTS)
	if(NOT __O_FILE)
		set(__O_FILE "${CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_ENTITLEMENTS}")
	endif()
	if(__O_FILE)
		# Relative: Xcode uses the top level directory
		cmake_path(ABSOLUTE_PATH __O_FILE BASE_DIRECTORY "${CMAKE_SOURCE_DIR}" NORMALIZE)
		if(NOT EXISTS "${__O_FILE}")
			message(FATAL_ERROR "${A_NAME_TARGET}: entitlements of ${__IN_APP} not found: ${__O_FILE}")
		endif()
		set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${__O_FILE}")
		file(READ "${__O_FILE}" __O_ENTITLEMENTS)
	endif()
	fAShareExtensionPlistMask(CONTENT "${__O_ENTITLEMENTS}" OUT_TEXT __O_MASK)
	string(FIND "${__O_MASK}" "${A_ASHARE_BUNDLE_ID}.ashare</string>" __O_INDEX)
	if(__O_INDEX EQUAL -1)
		string(FIND "${__O_MASK}" "<key>keychain-access-groups</key>" __O_INDEX)
		if(__O_INDEX EQUAL -1)
			fAShareExtensionPlistAdd(CONTENT __O_ENTITLEMENTS KEY keychain-access-groups
				ITEM "<string>$(AppIdentifierPrefix)${A_ASHARE_BUNDLE_ID}</string>"
			)
		endif()
		fAShareExtensionPlistAdd(CONTENT __O_ENTITLEMENTS KEY keychain-access-groups
			ITEM "<string>$(AppIdentifierPrefix)${A_ASHARE_BUNDLE_ID}.ashare</string>" LAST
		)
	endif()
	fAShareExtensionWrite(FILE "${__O_OUT}/App.entitlements" CONTENT "${__O_ENTITLEMENTS}")
	set_target_properties(${__IN_APP} PROPERTIES XCODE_ATTRIBUTE_CODE_SIGN_ENTITLEMENTS "${__O_OUT}/App.entitlements")

	# Embedding
	set_property(TARGET ${__IN_APP} APPEND PROPERTY XCODE_EMBED_APP_EXTENSIONS ${__O_EXTENSION})
	add_dependencies(${__IN_APP} ${__O_EXTENSION})

	message(STATUS "${A_NAME_TARGET}: ${__O_EXTENSION} (${A_ASHARE_BUNDLE_ID}.${A_NAME_TARGET}) embedded into ${__IN_APP}")

endfunction()


## ----------------------------------------
## @fName fAShareExtensionHandler
## @description
##   Adds the extension to every application linking AShare. Deferred to the
##   end of the top level configuration, when every target exists.
##
## @stdout WARNING when no application links AShare
## ----------------------------------------

function(fAShareExtensionHandler)

	get_property(A_NAME_TARGET GLOBAL PROPERTY A_ASHARE_EXTENSION_TARGET)

	set(__O_FOUND FALSE)
	fAShareExtensionTargets(DIRECTORY "${CMAKE_SOURCE_DIR}" OUT_TARGETS __O_TARGETS)

	foreach(__I_TARGET IN LISTS __O_TARGETS)

		get_target_property(__O_TYPE ${__I_TARGET} TYPE)
		get_target_property(__O_IS_BUNDLE ${__I_TARGET} MACOSX_BUNDLE)
		if(NOT __O_TYPE STREQUAL "EXECUTABLE" OR NOT __O_IS_BUNDLE)
			continue()
		endif()

		fAShareExtensionIsLinked(TARGET ${__I_TARGET} LIBRARY AShare OUT_RESULT __O_IS_LINKED)
		if(__O_IS_LINKED)
			fAShareExtensionAdd(APP ${__I_TARGET})
			set(__O_FOUND TRUE)
		endif()

	endforeach()

	if(NOT __O_FOUND)
		message(WARNING "${A_NAME_TARGET}: no application links AShare")
	endif()

endfunction()


## ----------------------------------------
## @fName fAShareExtensionDefer
## @description
##   Deferred again from the end of the top level configuration: after Qt's
##   own final steps for applications of the top level CMakeLists.txt.
## ----------------------------------------

function(fAShareExtensionDefer)

	cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL fAShareExtensionHandler)

endfunction()

cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL fAShareExtensionDefer)
