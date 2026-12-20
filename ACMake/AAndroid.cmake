include_guard(GLOBAL)

include("${CMAKE_CURRENT_LIST_DIR}/AFileSystem.cmake")


# ----------------------------------------
# @fName fAndroidTest
# @description Print message for testing module availability
# @stdout noreturn
# @stderr noreturn

function(fAndroidTest)

	message(STATUS "AAndroid module available")

endfunction()


## ----------------------------------------
## @fName fAddAndroidLibrary
## @description
##   Registers the Android parts of a library. At the end of the top level
##   configuration every application target (a target with
##   QT_ANDROID_PACKAGE_SOURCE_DIR) linking the library, directly or
##   through other libraries / ALIAS targets, gets symlinks in its
##   package directory, where Qt's build.gradle picks them up:
##
##    - JAVA_FILES    -> <package>/src/<file>       Java and Kotlin sources
##    - AIDL_FILES    -> <package>/aidl/<file>      AIDL interfaces
##    - RES_FILES     -> <package>/res/<file>       Android resources
##    - ASSETS_FILES  -> <package>/assets/<file>    raw assets
##    - LIBS_FILES    -> <package>/libs/<file>      prebuilt AAR / JAR
##    - MANIFEST      -> <package>/libs/<target>.aar
##      PROGUARD         (manifest and consumer ProGuard / R8 rules)
##    - GRADLE        -> <package>/aandroid/<target>/<file>
##
##   Manifest and ProGuard rules: Gradle merges them from an AAR only
##   (Qt's build.gradle adds every AAR in libs/), so they are packed into
##   <target>.aar (AndroidManifest.xml, proguard.txt), again only when one
##   of them changes.
##
##   Gradle script: the library's dependencies, repositories, plugins or
##   android { } settings (e.g. androidx / Firebase / Play Services
##   dependencies, the Kotlin plugin, buildFeatures { aidl true }). Every
##   package linking such libraries gets a generated
##   <package>/aandroid.gradle applying them; the application's
##   <package>/build.gradle applies it with one line at its end (checked):
##
##     apply from: 'aandroid.gradle'
##
##   Also:
##    - *_FILES default to every file in their directory matching:
##      JAVA *.java *.kt, AIDL *.aidl, RES and ASSETS every file,
##      LIBS *.aar *.jar; hidden files (.*) skipped; a new file re-runs
##      the configuration
##    - a MANIFEST / PROGUARD / GRADLE change re-runs the configuration
##    - RES_FILES are <type>[-<qualifiers>]/<file> (checked); resources
##      merge into the application's R class, name values files uniquely
##      (e.g. values/<library>_strings.xml)
##    - resource names (file names and the name of every values element,
##      e.g. <string name="app_name">) defined by two libraries, or by a
##      library and the application's own res/, stop with an error:
##      Gradle stops on them too, but later and without the owners; rename
##      them with the library name prefix (<library>_app_name); the
##      RES_PREFIX option makes the prefix a checked rule of the library
##    - every link is listed in a block of <package>/.gitignore, kept up to
##      date (the rest of the file is untouched, the block is removed with
##      the last link): the application's own files in src/ res/ ... stay
##      tracked
##    - Kotlin sources need the Kotlin Android plugin and AIDL files
##      buildFeatures { aidl true } (off by default since AGP 8): warning
##      when no Gradle script of the package mentions them
##    - two libraries providing the same package path stop with an error
##    - links made by an earlier configuration and no longer provided
##      (library or file removed) are deleted; only symlinks are deleted
##    - application packages given relative to their target directory
##    - any platform but Android: no-op, so it may be called unguarded
##
##   Library manifest rules (checked): a package attribute unique among
##   the application libraries, and <uses-sdk android:minSdkVersion=...>:
##   without it the manifest merger assumes API 1 and adds legacy
##   storage / phone permissions to the application.
##
## @arg TARGET <target>          Required. Library target (ALIAS accepted).
## @arg RES_PREFIX               Option. Every resource name starts with
##                               <library>_ (case ignored, "." as "_",
##                               styleables <Library><Name>).
## @arg JAVA_DIR <dir>           Java / Kotlin source root (package folders inside).
## @arg JAVA_FILES <files...>    Paths relative to JAVA_DIR. Default: every .java / .kt.
## @arg AIDL_DIR <dir>           AIDL source root (package folders inside).
## @arg AIDL_FILES <files...>    Paths relative to AIDL_DIR. Default: every .aidl.
## @arg RES_DIR <dir>            Resource directory (the res/ folder).
## @arg RES_FILES <files...>     Paths relative to RES_DIR. Default: every file.
## @arg ASSETS_DIR <dir>         Asset directory (the assets/ folder).
## @arg ASSETS_FILES <files...>  Paths relative to ASSETS_DIR. Default: every file.
## @arg LIBS_DIR <dir>           Directory of prebuilt AAR / JAR files.
## @arg LIBS_FILES <files...>    Paths relative to LIBS_DIR. Default: every .aar / .jar.
## @arg MANIFEST <file>          Library AndroidManifest.xml.
## @arg PROGUARD <file>          Consumer ProGuard / R8 rules. Needs MANIFEST.
## @arg GRADLE <file>            Gradle (Groovy) script applied by the application.
##
## Relative directories and files are resolved against
## CMAKE_CURRENT_SOURCE_DIR. At least one of the *_DIR, MANIFEST and
## GRADLE arguments is required.
##
## @stdout STATUS messages with the packed AAR, the registered packages
##         and the created links; WARNING for Kotlin / AIDL not enabled
## @exitcode FATAL_ERROR on wrong arguments, missing files or directories,
##           invalid manifest or resource path, a package path or resource
##           name given by two libraries, a resource name without prefix
##           (RES_PREFIX), or a GRADLE script not applied by build.gradle
## ----------------------------------------

function(fAddAndroidLibrary)

	if(NOT ANDROID)
		return()
	endif()

	set(__O_FUNCTION_NAME "fAddAndroidLibrary")
	set(__O_KINDS JAVA AIDL RES ASSETS LIBS)

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		"RES_PREFIX"
		"TARGET;JAVA_DIR;AIDL_DIR;RES_DIR;ASSETS_DIR;LIBS_DIR;MANIFEST;PROGUARD;GRADLE"
		"JAVA_FILES;AIDL_FILES;RES_FILES;ASSETS_FILES;LIBS_FILES"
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

	set(__O_ANY "${__IN_MANIFEST}${__IN_GRADLE}")
	foreach(__I_KIND IN LISTS __O_KINDS)
		if(__IN_${__I_KIND}_FILES AND NOT __IN_${__I_KIND}_DIR)
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: ${__I_KIND}_FILES needs ${__I_KIND}_DIR")
		endif()
		string(APPEND __O_ANY "${__IN_${__I_KIND}_DIR}")
	endforeach()
	if(NOT __O_ANY)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: a *_DIR, MANIFEST or GRADLE argument is required")
	endif()
	if(__IN_RES_PREFIX AND NOT __IN_RES_DIR)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: RES_PREFIX needs RES_DIR")
	endif()
	if(__IN_PROGUARD AND NOT __IN_MANIFEST)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: PROGUARD needs MANIFEST (both are packed into one AAR)")
	endif()

	get_target_property(__O_ALIASED ${__IN_TARGET} ALIASED_TARGET)
	if(__O_ALIASED)
		set(__IN_TARGET ${__O_ALIASED})
	endif()
	get_target_property(__O_IMPORTED ${__IN_TARGET} IMPORTED)
	if(__O_IMPORTED)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target '${__IN_TARGET}' is imported")
	endif()

	# Directories of files -> src/ aidl/ res/ assets/ libs/
	set(__O_PATTERNS_JAVA *.java *.kt)
	set(__O_PATTERNS_AIDL *.aidl)
	set(__O_PATTERNS_RES *)
	set(__O_PATTERNS_ASSETS *)
	set(__O_PATTERNS_LIBS *.aar *.jar)

	foreach(__I_KIND IN LISTS __O_KINDS)
		if(NOT __IN_${__I_KIND}_DIR)
			continue()
		endif()
		fAndroidFilesHandler(
			FUNCTION ${__O_FUNCTION_NAME}
			KIND ${__I_KIND}
			DIRECTORY "${__IN_${__I_KIND}_DIR}"
			PATTERNS ${__O_PATTERNS_${__I_KIND}}
			FILES ${__IN_${__I_KIND}_FILES}
			OUT_DIRECTORY __O_DIR
			OUT_FILES __O_FILES
		)
		set_target_properties(${__IN_TARGET} PROPERTIES
			A_ANDROID_${__I_KIND}_DIR "${__O_DIR}"
			A_ANDROID_${__I_KIND}_FILES "${__O_FILES}"
		)
	endforeach()

	# Resources: <type>[-<qualifiers>]/<file>, anything else is rejected by aapt
	if(__IN_RES_DIR)

		get_target_property(__O_DIR ${__IN_TARGET} A_ANDROID_RES_DIR)
		get_target_property(__O_FILES ${__IN_TARGET} A_ANDROID_RES_FILES)
		foreach(__I_FILE IN LISTS __O_FILES)
			if(NOT __I_FILE MATCHES "^(anim|animator|color|drawable|font|interpolator|layout|menu|mipmap|navigation|raw|transition|values|xml)(-[^/]+)?/[^/]+$")
				message(FATAL_ERROR
					"${__O_FUNCTION_NAME}: RES_FILES item is not <type>[-<qualifiers>]/<file>: "
					"${__I_FILE} (RES_DIR is the res/ folder itself)"
				)
			endif()
		endforeach()

		# Resource names, checked against the other libraries of each application
		fAndroidResourcesHandler(
			FUNCTION ${__O_FUNCTION_NAME}
			DIRECTORY "${__O_DIR}"
			FILES ${__O_FILES}
			OUT_NAMES __O_NAMES
		)
		set_target_properties(${__IN_TARGET} PROPERTIES A_ANDROID_RES_NAMES "${__O_NAMES}")

		# RES_PREFIX: every name starts with the library name (case ignored)
		if(__IN_RES_PREFIX)
			string(MAKE_C_IDENTIFIER "${__IN_TARGET}" __O_PREFIX)
			string(TOLOWER "${__O_PREFIX}_" __O_PREFIX)
			set(__O_WRONG)
			foreach(__I_NAME IN LISTS __O_NAMES)
				string(REGEX REPLACE "^[^/]*/" "" __O_NAME "${__I_NAME}")
				string(TOLOWER "${__O_NAME}" __O_NAME)
				# Styleables are class names: <Library><Name>, no "_" needed
				set(__O_EXPECTED "${__O_PREFIX}")
				if(__I_NAME MATCHES "^styleable/")
					string(REGEX REPLACE "_$" "" __O_EXPECTED "${__O_PREFIX}")
				endif()
				string(FIND "${__O_NAME}" "${__O_EXPECTED}" __O_INDEX)
				if(NOT __O_INDEX EQUAL 0)
					list(APPEND __O_WRONG "${__I_NAME}")
				endif()
			endforeach()
			if(__O_WRONG)
				list(JOIN __O_WRONG "\n  " __O_WRONG)
				message(FATAL_ERROR
					"${__O_FUNCTION_NAME}: RES_PREFIX: resource names of ${__IN_TARGET} must start "
					"with ${__O_PREFIX} (case ignored, \".\" as \"_\", e.g. ${__O_PREFIX}title, "
					"style ${__IN_TARGET}.Theme, styleable ${__IN_TARGET}View), not:\n  ${__O_WRONG}"
				)
			endif()
		endif()

	endif()

	# Manifest + ProGuard rules -> <target>.aar -> libs/
	if(__IN_MANIFEST)
		fAndroidAarHandler(
			FUNCTION ${__O_FUNCTION_NAME}
			TARGET ${__IN_TARGET}
			MANIFEST "${__IN_MANIFEST}"
			PROGUARD "${__IN_PROGUARD}"
			OUT_DIRECTORY __O_DIR
			OUT_FILE __O_FILE
		)
		set_target_properties(${__IN_TARGET} PROPERTIES
			A_ANDROID_AAR_DIR "${__O_DIR}"
			A_ANDROID_AAR_FILES "${__O_FILE}"
		)
	endif()

	# Gradle script -> aandroid/<target>/
	if(__IN_GRADLE)
		cmake_path(ABSOLUTE_PATH __IN_GRADLE BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE)
		if(NOT EXISTS "${__IN_GRADLE}" OR IS_DIRECTORY "${__IN_GRADLE}")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: GRADLE not found: ${__IN_GRADLE}")
		endif()
		set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${__IN_GRADLE}")
		cmake_path(GET __IN_GRADLE PARENT_PATH __O_DIR)
		cmake_path(GET __IN_GRADLE FILENAME __O_FILE)
		set_target_properties(${__IN_TARGET} PROPERTIES
			A_ANDROID_GRADLE_DIR "${__O_DIR}"
			A_ANDROID_GRADLE_FILES "${__O_FILE}"
		)
	endif()

	set_property(GLOBAL APPEND PROPERTY A_ANDROID_LIBRARIES ${__IN_TARGET})

	# One handler for all libraries, at the end of the top level
	# configuration, when every application target exists
	get_property(__O_SCHEDULED GLOBAL PROPERTY A_ANDROID_HANDLER_SCHEDULED)
	if(NOT __O_SCHEDULED)
		cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL fAndroidAddLibraryHandler)
		set_property(GLOBAL PROPERTY A_ANDROID_HANDLER_SCHEDULED TRUE)
	endif()

endfunction()


## ----------------------------------------
## @fName fAndroidFilesHandler
## @description
##   Internal: resolves a directory and its file list (relative paths),
##   globbing PATTERNS when no file is given (hidden files skipped).
##
## @arg FUNCTION <name>          Required. Caller name for messages.
## @arg KIND <name>             Required. Argument group for messages.
## @arg DIRECTORY <dir>          Required. Relative to CMAKE_CURRENT_SOURCE_DIR.
## @arg PATTERNS <globs...>      Required. Globs used when FILES is empty.
## @arg FILES <files...>         Paths relative to DIRECTORY.
## @arg OUT_DIRECTORY <var>      Required. Receives the absolute directory.
## @arg OUT_FILES <var>          Required. Receives the relative file list.
## ----------------------------------------

function(fAndroidFilesHandler)

	set(__O_FUNCTION_NAME "fAndroidFilesHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"FUNCTION;KIND;DIRECTORY;OUT_DIRECTORY;OUT_FILES"
		"PATTERNS;FILES"
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	foreach(__I_ARGUMENT IN ITEMS FUNCTION KIND DIRECTORY OUT_DIRECTORY OUT_FILES PATTERNS)
		if(NOT __IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	cmake_path(ABSOLUTE_PATH __IN_DIRECTORY BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE)
	string(REGEX REPLACE "/$" "" __IN_DIRECTORY "${__IN_DIRECTORY}")
	if(NOT IS_DIRECTORY "${__IN_DIRECTORY}")
		message(FATAL_ERROR "${__IN_FUNCTION}: ${__IN_KIND}_DIR not found: ${__IN_DIRECTORY}")
	endif()

	set(__O_FILES)

	if(__IN_FILES)
		foreach(__I_FILE IN LISTS __IN_FILES)
			if(IS_ABSOLUTE "${__I_FILE}")
				file(RELATIVE_PATH __I_FILE "${__IN_DIRECTORY}" "${__I_FILE}")
			endif()
			if(NOT EXISTS "${__IN_DIRECTORY}/${__I_FILE}")
				message(FATAL_ERROR "${__IN_FUNCTION}: ${__IN_KIND}_FILES item not found: ${__IN_DIRECTORY}/${__I_FILE}")
			endif()
			list(APPEND __O_FILES "${__I_FILE}")
		endforeach()
	else()
		set(__O_GLOBS)
		foreach(__I_PATTERN IN LISTS __IN_PATTERNS)
			list(APPEND __O_GLOBS "${__IN_DIRECTORY}/${__I_PATTERN}")
		endforeach()
		file(GLOB_RECURSE __O_FILES CONFIGURE_DEPENDS RELATIVE "${__IN_DIRECTORY}" ${__O_GLOBS})
		# Hidden files and folders (.DS_Store, .gitkeep, ...)
		list(FILTER __O_FILES EXCLUDE REGEX "(^|/)[.]")
		list(SORT __O_FILES)
		if(NOT __O_FILES)
			message(FATAL_ERROR "${__IN_FUNCTION}: no ${__IN_PATTERNS} file in ${__IN_KIND}_DIR ${__IN_DIRECTORY}")
		endif()
	endif()

	set(${__IN_OUT_DIRECTORY} "${__IN_DIRECTORY}" PARENT_SCOPE)
	set(${__IN_OUT_FILES} "${__O_FILES}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAndroidAarHandler
## @description
##   Internal: checks a library manifest and packs it, with the optional
##   consumer ProGuard rules, into <binary dir>/AAndroid/<target>/<target>.aar
##   (AndroidManifest.xml, proguard.txt), only when the AAR is missing or
##   an input changed. A change re-runs the configuration.
##
## @arg FUNCTION <name>          Required. Caller name for messages.
## @arg TARGET <target>          Required. Library target (not ALIAS).
## @arg MANIFEST <file>          Required. Library AndroidManifest.xml.
## @arg PROGUARD <file>          Consumer ProGuard / R8 rules.
## @arg OUT_DIRECTORY <var>      Required. Receives the AAR directory.
## @arg OUT_FILE <var>           Required. Receives the AAR file name.
## ----------------------------------------

function(fAndroidAarHandler)

	set(__O_FUNCTION_NAME "fAndroidAarHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"FUNCTION;TARGET;MANIFEST;PROGUARD;OUT_DIRECTORY;OUT_FILE"
		""
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	foreach(__I_ARGUMENT IN ITEMS FUNCTION TARGET MANIFEST OUT_DIRECTORY OUT_FILE)
		if(NOT __IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	# AAR entries and their sources
	set(__O_ENTRIES)
	set(__O_SOURCES)

	foreach(__I_INPUT IN ITEMS MANIFEST:AndroidManifest.xml PROGUARD:proguard.txt)
		string(REPLACE ":" ";" __I_INPUT "${__I_INPUT}")
		list(GET __I_INPUT 0 __O_ARGUMENT)
		list(GET __I_INPUT 1 __O_ENTRY)
		if(NOT __IN_${__O_ARGUMENT})
			continue()
		endif()
		cmake_path(ABSOLUTE_PATH __IN_${__O_ARGUMENT} BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE)
		if(NOT EXISTS "${__IN_${__O_ARGUMENT}}" OR IS_DIRECTORY "${__IN_${__O_ARGUMENT}}")
			message(FATAL_ERROR "${__IN_FUNCTION}: ${__O_ARGUMENT} not found: ${__IN_${__O_ARGUMENT}}")
		endif()
		list(APPEND __O_ENTRIES "${__O_ENTRY}")
		list(APPEND __O_SOURCES "${__IN_${__O_ARGUMENT}}")
	endforeach()

	file(READ "${__IN_MANIFEST}" __O_CONTENT)
	# Comments removed (no lazy match in CMake regex: no "--" inside)
	string(REGEX REPLACE "<!--([^-]|-[^-])*-->" "" __O_CONTENT "${__O_CONTENT}")
	if(NOT __O_CONTENT MATCHES "<manifest[^>]*[ \t\r\n]package=\"[^\"]+\"")
		message(FATAL_ERROR
			"${__IN_FUNCTION}: ${__IN_MANIFEST}: <manifest> needs a package attribute, "
			"unique among the application libraries"
		)
	endif()
	if(NOT __O_CONTENT MATCHES "<uses-sdk[^>]*android:minSdkVersion=")
		message(FATAL_ERROR
			"${__IN_FUNCTION}: ${__IN_MANIFEST}: <uses-sdk android:minSdkVersion=...> is required, "
			"without it the manifest merger adds legacy storage / phone permissions "
			"to the application"
		)
	endif()

	set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${__O_SOURCES})

	string(TOLOWER "${__IN_TARGET}.aar" __O_FILE)
	set(__O_DIR "${CMAKE_CURRENT_BINARY_DIR}/AAndroid/${__IN_TARGET}")
	set(__O_STAGE "${__O_DIR}/aar")
	set(__O_AAR "${__O_DIR}/${__O_FILE}")

	# The input list is rewritten only when it changes (PROGUARD added / removed)
	list(JOIN __O_SOURCES "\n" __O_INPUTS)
	file(CONFIGURE OUTPUT "${__O_DIR}/inputs.txt" CONTENT "${__O_INPUTS}\n" @ONLY)

	set(__O_PACK FALSE)
	foreach(__I_SOURCE IN LISTS __O_SOURCES ITEMS "${__O_DIR}/inputs.txt")
		if(NOT EXISTS "${__O_AAR}" OR "${__I_SOURCE}" IS_NEWER_THAN "${__O_AAR}")
			set(__O_PACK TRUE)
		endif()
	endforeach()

	if(__O_PACK)
		# The entries have fixed names at the archive root: packed from a staging copy
		file(REMOVE_RECURSE "${__O_STAGE}")
		file(MAKE_DIRECTORY "${__O_STAGE}")
		foreach(__I_ENTRY __I_SOURCE IN ZIP_LISTS __O_ENTRIES __O_SOURCES)
			file(COPY_FILE "${__I_SOURCE}" "${__O_STAGE}/${__I_ENTRY}")
		endforeach()
		file(REMOVE "${__O_AAR}")
		execute_process(
			COMMAND ${CMAKE_COMMAND} -E tar cf "${__O_AAR}" --format=zip ${__O_ENTRIES}
			WORKING_DIRECTORY "${__O_STAGE}"
			RESULT_VARIABLE __O_RESULT
		)
		if(NOT __O_RESULT EQUAL 0)
			message(FATAL_ERROR "${__IN_FUNCTION}: can't pack ${__O_AAR}: ${__O_RESULT}")
		endif()
		message(STATUS "${__IN_TARGET}: ${__O_AAR} packed (${__O_ENTRIES})")
	endif()

	set(${__IN_OUT_DIRECTORY} "${__O_DIR}" PARENT_SCOPE)
	set(${__IN_OUT_FILE} "${__O_FILE}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAndroidResourcesHandler
## @description
##   Internal: names of the resources a set of res/ files defines, as
##   <type>/<name> (R class form: "." -> "_"), without duplicates.
##   File resources give their file name without extension
##   (drawable/icon.png -> drawable/icon); values files give every
##   element of <resources> (<string name="title"> -> string/title,
##   <string-array> -> array, <declare-styleable> -> styleable,
##   <item type="dimen"> -> dimen). Ids are skipped: an id declared
##   twice is one id. Paths not <type>[-<qualifiers>]/<file> are skipped.
##
## @arg FUNCTION <name>          Required. Caller name for messages.
## @arg DIRECTORY <dir>          Required. The res/ folder.
## @arg FILES <files...>         Paths relative to DIRECTORY.
## @arg OUT_NAMES <var>          Required. Receives the <type>/<name> list.
## ----------------------------------------

function(fAndroidResourcesHandler)

	set(__O_FUNCTION_NAME "fAndroidResourcesHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"FUNCTION;DIRECTORY;OUT_NAMES"
		"FILES"
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	foreach(__I_ARGUMENT IN ITEMS FUNCTION DIRECTORY OUT_NAMES)
		if(NOT __IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	set(__O_NAMES)

	foreach(__I_FILE IN LISTS __IN_FILES)
		if(NOT __I_FILE MATCHES "^(anim|animator|color|drawable|font|interpolator|layout|menu|mipmap|navigation|raw|transition|values|xml)(-[^/]+)?/([^/]+)$")
			continue()
		endif()
		set(__O_TYPE "${CMAKE_MATCH_1}")
		set(__O_NAME "${CMAKE_MATCH_3}")

		# File resource: the name is the file name without extension (icon.9.png -> icon)
		if(NOT __O_TYPE STREQUAL "values")
			string(REGEX REPLACE "[.].*$" "" __O_NAME "${__O_NAME}")
			list(APPEND __O_NAMES "${__O_TYPE}/${__O_NAME}")
			continue()
		endif()

		# Values file: the elements directly inside <resources> (depth 1).
		# Comments removed; ";" "[" "]" removed, they would split or join the tag list
		file(READ "${__IN_DIRECTORY}/${__I_FILE}" __O_CONTENT)
		string(REGEX REPLACE "<!--([^-]|-[^-])*-->" "" __O_CONTENT "${__O_CONTENT}")
		string(REGEX REPLACE "[];[]" "" __O_CONTENT "${__O_CONTENT}")
		string(REGEX MATCHALL "<[^>]*>" __O_TAGS "${__O_CONTENT}")

		set(__O_DEPTH 0)
		foreach(__I_TAG IN LISTS __O_TAGS)
			if(__I_TAG MATCHES "^<[?!]")
				continue()
			endif()
			if(__I_TAG MATCHES "^</")
				math(EXPR __O_DEPTH "${__O_DEPTH} - 1")
				continue()
			endif()

			if(__O_DEPTH EQUAL 1 AND __I_TAG MATCHES "^<([^ \t\r\n/>]+)")
				set(__O_ELEMENT "${CMAKE_MATCH_1}")
				set(__O_TYPE "${__O_ELEMENT}")
				if(__O_ELEMENT MATCHES "^(string-array|integer-array|array)$")
					set(__O_TYPE "array")
				elseif(__O_ELEMENT STREQUAL "declare-styleable")
					set(__O_TYPE "styleable")
				elseif(__O_ELEMENT STREQUAL "item")
					set(__O_TYPE "")
					if(__I_TAG MATCHES "[ \t\r\n]type=[\"']([^\"']+)[\"']")
						set(__O_TYPE "${CMAKE_MATCH_1}")
					endif()
				endif()
				if(__O_TYPE AND NOT __O_TYPE MATCHES "^(id|public|eat-comment|skip)$"
					AND __I_TAG MATCHES "[ \t\r\n]name=[\"']([^\"']+)[\"']"
				)
					list(APPEND __O_NAMES "${__O_TYPE}/${CMAKE_MATCH_1}")
				endif()
			endif()

			if(NOT __I_TAG MATCHES "/>$")
				math(EXPR __O_DEPTH "${__O_DEPTH} + 1")
			endif()
		endforeach()
	endforeach()

	# R class form: Theme.Lib and Theme_Lib are the same field
	string(REPLACE "." "_" __O_NAMES "${__O_NAMES}")
	list(REMOVE_DUPLICATES __O_NAMES)

	set(${__IN_OUT_NAMES} "${__O_NAMES}" PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAndroidGitIgnoreHandler
## @description
##   Internal: writes CONTENT as the AAndroid block of <PACKAGE>/.gitignore,
##   keeping every other line of the file. Empty CONTENT removes the block,
##   and the file when nothing else is left in it. The file is written
##   only when it changes.
##
## @arg PACKAGE <dir>            Required. Application package directory.
## @arg CONTENT <text>           Block lines ("\n" terminated), may be empty.
## ----------------------------------------

function(fAndroidGitIgnoreHandler)

	set(__O_FUNCTION_NAME "fAndroidGitIgnoreHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"PACKAGE;CONTENT"
		""
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	if(NOT __IN_PACKAGE)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument PACKAGE")
	endif()

	set(__O_FILE "${__IN_PACKAGE}/.gitignore")
	set(__O_BEGIN "# >>> AAndroid.cmake: symlinks made by fAndroidAddLibrary, do not edit this block\n")
	set(__O_END "# <<< AAndroid.cmake\n")

	set(__O_OLD "")
	if(EXISTS "${__O_FILE}")
		file(READ "${__O_FILE}" __O_OLD)
	endif()

	# The file without the block
	set(__O_REST "${__O_OLD}")
	string(FIND "${__O_OLD}" "${__O_BEGIN}" __O_BEGIN_INDEX)
	string(FIND "${__O_OLD}" "${__O_END}" __O_END_INDEX)
	if(__O_BEGIN_INDEX GREATER -1 AND __O_END_INDEX GREATER __O_BEGIN_INDEX)
		string(LENGTH "${__O_END}" __O_END_LENGTH)
		math(EXPR __O_END_INDEX "${__O_END_INDEX} + ${__O_END_LENGTH}")
		string(SUBSTRING "${__O_OLD}" 0 ${__O_BEGIN_INDEX} __O_HEAD)
		string(SUBSTRING "${__O_OLD}" ${__O_END_INDEX} -1 __O_TAIL)
		set(__O_REST "${__O_HEAD}${__O_TAIL}")
	endif()

	set(__O_NEW "${__O_REST}")
	if(__IN_CONTENT)
		if(__O_NEW AND NOT __O_NEW MATCHES "\n$")
			string(APPEND __O_NEW "\n")
		endif()
		string(APPEND __O_NEW "${__O_BEGIN}${__IN_CONTENT}${__O_END}")
	endif()

	if(__O_NEW STREQUAL __O_OLD)
		return()
	endif()
	if(__O_NEW MATCHES "^[ \t\r\n]*$")
		if(EXISTS "${__O_FILE}")
			file(REMOVE "${__O_FILE}")
			message(STATUS "Removed ${__O_FILE}: no AAndroid symlink left")
		endif()
		return()
	endif()
	file(WRITE "${__O_FILE}" "${__O_NEW}")
	message(STATUS "Updated ${__O_FILE}")

endfunction()


## ----------------------------------------
## @fName fAndroidTargetsHandler
## @description Internal: every buildsystem target of a directory tree.
##
## @arg DIRECTORY <dir>          Required. Root of the directory tree.
## @arg OUT_TARGETS <var>        Required. Receives the target list.
## ----------------------------------------

function(fAndroidTargetsHandler)

	set(__O_FUNCTION_NAME "fAndroidTargetsHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"DIRECTORY;OUT_TARGETS"
		""
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	foreach(__I_ARGUMENT IN ITEMS DIRECTORY OUT_TARGETS)
		if(NOT __IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	get_property(__O_TARGETS DIRECTORY "${__IN_DIRECTORY}" PROPERTY BUILDSYSTEM_TARGETS)
	get_property(__O_SUBDIRECTORIES DIRECTORY "${__IN_DIRECTORY}" PROPERTY SUBDIRECTORIES)
	foreach(__I_DIRECTORY IN LISTS __O_SUBDIRECTORIES)
		fAndroidTargetsHandler(DIRECTORY "${__I_DIRECTORY}" OUT_TARGETS __O_SUBTARGETS)
		list(APPEND __O_TARGETS ${__O_SUBTARGETS})
	endforeach()

	set(${__IN_OUT_TARGETS} ${__O_TARGETS} PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAndroidLinkedHandler
## @description
##   Internal: every target TARGET links, directly or through other
##   targets (ALIAS resolved), TARGET included. Items behind conditional
##   generator expressions (e.g. $<$<CONFIG:Debug>:...>) are not followed.
##
## @arg TARGET <target>          Required. Target to start from.
## @arg OUT_TARGETS <var>        Required. Receives the target list.
## ----------------------------------------

function(fAndroidLinkedHandler)

	set(__O_FUNCTION_NAME "fAndroidLinkedHandler")

	cmake_parse_arguments(PARSE_ARGV 0 __IN
		""
		"TARGET;OUT_TARGETS"
		""
	)
	if(__IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${__IN_UNPARSED_ARGUMENTS}")
	endif()
	foreach(__I_ARGUMENT IN ITEMS TARGET OUT_TARGETS)
		if(NOT __IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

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
				string(REGEX REPLACE
					"^[$]<(LINK_ONLY|BUILD_INTERFACE|BUILD_LOCAL_INTERFACE):(.*)>$" "\\2"
					__I_ITEM "${__I_ITEM}"
				)
				# Directory markers (::@...) and other generator expressions
				if(__I_ITEM MATCHES "^::@" OR __I_ITEM MATCHES "[$]<")
					continue()
				endif()
				list(APPEND __O_QUEUE "${__I_ITEM}")
			endforeach()
		endforeach()

	endwhile()

	set(${__IN_OUT_TARGETS} ${__O_SEEN} PARENT_SCOPE)

endfunction()


## ----------------------------------------
## @fName fAndroidAddLibraryHandler
## @description
##   Internal, deferred to the end of the top level configuration by
##   fAndroidAddLibrary: links the registered libraries' parts into the
##   package directory of every application target linking them,
##   checks path conflicts, deletes the links left by an earlier
##   configuration that are no longer provided, generates
##   <package>/aandroid.gradle, checks the application Gradle files and
##   resource names, and keeps <package>/.gitignore up to date.
## ----------------------------------------

function(fAndroidAddLibraryHandler)

	set(__O_FUNCTION_NAME "fAddAndroidLibrary")

	get_property(__O_LIBRARIES GLOBAL PROPERTY A_ANDROID_LIBRARIES)
	list(REMOVE_DUPLICATES __O_LIBRARIES)
	fAndroidTargetsHandler(DIRECTORY "${CMAKE_SOURCE_DIR}" OUT_TARGETS __O_TARGETS)

	set(__O_LINKS)
	set(__O_OWNERS)
	set(__O_JOBS)
	set(__O_USED)
	set(__O_PACKAGES)

	# Collect: application package / library / kind, and check conflicts
	foreach(__I_APPLICATION IN LISTS __O_TARGETS)

		get_target_property(__O_PACKAGE "${__I_APPLICATION}" QT_ANDROID_PACKAGE_SOURCE_DIR)
		if(NOT __O_PACKAGE OR __O_PACKAGE MATCHES "[$]<")
			continue()
		endif()
		get_target_property(__O_SOURCE_DIR "${__I_APPLICATION}" SOURCE_DIR)
		cmake_path(ABSOLUTE_PATH __O_PACKAGE BASE_DIRECTORY "${__O_SOURCE_DIR}" NORMALIZE)
		string(REGEX REPLACE "/$" "" __O_PACKAGE "${__O_PACKAGE}")
		# Per package data: __O_<key>_GRADLE (scripts), _TEXT (their content), _KOTLIN,
		# _AIDL, _RES_NAMES / _RES_OWNERS (resource names and who defines them)
		string(MD5 __O_KEY "${__O_PACKAGE}")

		fAndroidLinkedHandler(TARGET "${__I_APPLICATION}" OUT_TARGETS __O_LINKED)

		foreach(__I_LIBRARY IN LISTS __O_LIBRARIES)

			if(NOT __I_LIBRARY IN_LIST __O_LINKED)
				continue()
			endif()
			list(APPEND __O_USED ${__I_LIBRARY})
			message(STATUS "${__I_LIBRARY}: Android parts registered for ${__I_APPLICATION} in ${__O_PACKAGE}")

			if(NOT __O_PACKAGE IN_LIST __O_PACKAGES)
				list(APPEND __O_PACKAGES "${__O_PACKAGE}")
				list(APPEND __O_LINKS "${__O_PACKAGE}/aandroid.gradle")
				list(APPEND __O_OWNERS "${__O_FUNCTION_NAME}")
				set(__O_${__O_KEY}_GRADLE)
				set(__O_${__O_KEY}_TEXT)
				set(__O_${__O_KEY}_KOTLIN FALSE)
				set(__O_${__O_KEY}_AIDL FALSE)

				# The application's own resources: files in <package>/res that are not links
				file(GLOB_RECURSE __O_FILES LIST_DIRECTORIES false RELATIVE "${__O_PACKAGE}/res" "${__O_PACKAGE}/res/*")
				set(__O_OWN_FILES)
				foreach(__I_FILE IN LISTS __O_FILES)
					if(NOT IS_SYMLINK "${__O_PACKAGE}/res/${__I_FILE}")
						list(APPEND __O_OWN_FILES "${__I_FILE}")
					endif()
				endforeach()
				fAndroidResourcesHandler(
					FUNCTION ${__O_FUNCTION_NAME}
					DIRECTORY "${__O_PACKAGE}/res"
					FILES ${__O_OWN_FILES}
					OUT_NAMES __O_NAMES
				)
				set(__O_${__O_KEY}_RES_NAMES ${__O_NAMES})
				set(__O_${__O_KEY}_RES_OWNERS)
				foreach(__I_NAME IN LISTS __O_NAMES)
					list(APPEND __O_${__O_KEY}_RES_OWNERS "${__I_APPLICATION} (${__O_PACKAGE}/res)")
				endforeach()
			endif()

			# Resource names: one owner each in a package
			get_target_property(__O_NAMES ${__I_LIBRARY} A_ANDROID_RES_NAMES)
			if(NOT __O_NAMES)
				set(__O_NAMES)
			endif()
			string(MAKE_C_IDENTIFIER "${__I_LIBRARY}" __O_PREFIX)
			string(TOLOWER "${__O_PREFIX}_" __O_PREFIX)
			foreach(__I_NAME IN LISTS __O_NAMES)
				list(FIND __O_${__O_KEY}_RES_NAMES "${__I_NAME}" __O_INDEX)
				if(__O_INDEX EQUAL -1)
					list(APPEND __O_${__O_KEY}_RES_NAMES "${__I_NAME}")
					list(APPEND __O_${__O_KEY}_RES_OWNERS "${__I_LIBRARY}")
					continue()
				endif()
				list(GET __O_${__O_KEY}_RES_OWNERS ${__O_INDEX} __O_OWNER)
				if(NOT __O_OWNER STREQUAL __I_LIBRARY)
					string(REGEX REPLACE "^[^/]*/" "" __O_NAME "${__I_NAME}")
					message(FATAL_ERROR
						"${__O_FUNCTION_NAME}: resource ${__I_NAME} is defined by both "
						"${__O_OWNER} and ${__I_LIBRARY} (in ${__O_PACKAGE}): Gradle's resource "
						"merge stops on it. Rename it in ${__I_LIBRARY} with the library name "
						"prefix, e.g. ${__O_PREFIX}${__O_NAME}, and its uses (R.*.${__O_NAME}, "
						"@*/${__O_NAME}); the RES_PREFIX option keeps the library prefixed"
					)
				endif()
			endforeach()

			foreach(__I_KIND IN ITEMS JAVA:src AIDL:aidl RES:res ASSETS:assets LIBS:libs AAR:libs GRADLE:aandroid)

				string(REPLACE ":" ";" __I_KIND "${__I_KIND}")
				list(GET __I_KIND 0 __O_KIND)
				list(GET __I_KIND 1 __O_FOLDER)
				get_target_property(__O_DIR ${__I_LIBRARY} A_ANDROID_${__O_KIND}_DIR)
				get_target_property(__O_FILES ${__I_LIBRARY} A_ANDROID_${__O_KIND}_FILES)
				if(NOT __O_FILES)
					continue()
				endif()
				# Gradle scripts may share a name: one folder per library
				if(__O_KIND STREQUAL "GRADLE")
					string(APPEND __O_FOLDER "/${__I_LIBRARY}")
				endif()

				foreach(__I_FILE IN LISTS __O_FILES)
					set(__O_LINK "${__O_PACKAGE}/${__O_FOLDER}/${__I_FILE}")
					list(FIND __O_LINKS "${__O_LINK}" __O_INDEX)
					if(__O_INDEX EQUAL -1)
						list(APPEND __O_LINKS "${__O_LINK}")
						list(APPEND __O_OWNERS "${__I_LIBRARY}")
					else()
						list(GET __O_OWNERS ${__O_INDEX} __O_OWNER)
						if(NOT __O_OWNER STREQUAL __I_LIBRARY)
							message(FATAL_ERROR
								"${__O_FUNCTION_NAME}: ${__O_LINK} is provided by both "
								"${__O_OWNER} and ${__I_LIBRARY}"
							)
						endif()
					endif()

					if(__O_KIND STREQUAL "JAVA" AND __I_FILE MATCHES "[.]kt$")
						set(__O_${__O_KEY}_KOTLIN TRUE)
					elseif(__O_KIND STREQUAL "AIDL")
						set(__O_${__O_KEY}_AIDL TRUE)
					elseif(__O_KIND STREQUAL "GRADLE" AND NOT "${__O_FOLDER}/${__I_FILE}" IN_LIST __O_${__O_KEY}_GRADLE)
						list(APPEND __O_${__O_KEY}_GRADLE "${__O_FOLDER}/${__I_FILE}")
						file(READ "${__O_DIR}/${__I_FILE}" __O_CONTENT)
						string(APPEND __O_${__O_KEY}_TEXT "${__O_CONTENT}\n")
					endif()
				endforeach()
				list(APPEND __O_JOBS "${__I_LIBRARY}|${__O_KIND}|${__O_PACKAGE}/${__O_FOLDER}")

			endforeach()

		endforeach()

	endforeach()

	# Links from an earlier configuration no longer provided
	set(__O_RECORD "${CMAKE_BINARY_DIR}/AAndroid/links.txt")
	if(EXISTS "${__O_RECORD}")
		file(STRINGS "${__O_RECORD}" __O_OLD_LINKS)
		foreach(__I_LINK IN LISTS __O_OLD_LINKS)
			if(NOT __I_LINK IN_LIST __O_LINKS AND IS_SYMLINK "${__I_LINK}")
				file(REMOVE "${__I_LINK}")
				message(STATUS "Removed symlink no longer provided: ${__I_LINK}")
			endif()
		endforeach()
	endif()

	# Create
	list(REMOVE_DUPLICATES __O_JOBS)
	foreach(__I_JOB IN LISTS __O_JOBS)
		string(REPLACE "|" ";" __I_JOB "${__I_JOB}")
		list(GET __I_JOB 0 __O_LIBRARY)
		list(GET __I_JOB 1 __O_KIND)
		list(GET __I_JOB 2 __O_DESTINATION)
		fCreateSymlinksForTarget(
			TARGET ${__O_LIBRARY}
			BASE_DIR A_ANDROID_${__O_KIND}_DIR
			FILES A_ANDROID_${__O_KIND}_FILES
			DESTINATION "${__O_DESTINATION}"
		)
	endforeach()

	# Per package: aandroid.gradle and checks of the application Gradle files
	foreach(__I_PACKAGE IN LISTS __O_PACKAGES)

		string(MD5 __O_KEY "${__I_PACKAGE}")

		# Generated even without library scripts: the apply line never breaks.
		# Rewritten only when its content changes (no Gradle rebuild otherwise)
		set(__O_CONTENT
			"// Generated by AAndroid.cmake (fAndroidAddLibrary): do not edit.\n"
			"// Applies the Gradle scripts of the libraries linked by the application.\n"
			"// Applied at the end of build.gradle by: apply from: 'aandroid.gradle'\n"
		)
		string(JOIN "" __O_CONTENT ${__O_CONTENT})
		foreach(__I_SCRIPT IN LISTS __O_${__O_KEY}_GRADLE)
			string(APPEND __O_CONTENT "apply from: \"\${projectDir}/${__I_SCRIPT}\"\n")
		endforeach()
		set(__O_GENERATED "${CMAKE_BINARY_DIR}/AAndroid/packages/${__O_KEY}/aandroid.gradle")
		file(CONFIGURE OUTPUT "${__O_GENERATED}" CONTENT "${__O_CONTENT}" @ONLY)
		fCreateSymlink(TARGET "${__O_GENERATED}" LINK "${__I_PACKAGE}/aandroid.gradle")

		# Every Gradle text of the package, "//" comments removed
		set(__O_TEXT "${__O_${__O_KEY}_TEXT}")
		set(__O_APPLIED FALSE)
		set(__O_BUILD_GRADLE "${__I_PACKAGE}/build.gradle")
		if(EXISTS "${__O_BUILD_GRADLE}")
			file(READ "${__O_BUILD_GRADLE}" __O_CONTENT)
			string(REGEX REPLACE "//[^\n]*" "" __O_CONTENT "${__O_CONTENT}")
			if(__O_CONTENT MATCHES "apply[ \t(]+from[ \t]*:[ \t]*[\"'][^\"']*aandroid[.]gradle[\"']")
				set(__O_APPLIED TRUE)
			endif()
			string(APPEND __O_TEXT "${__O_CONTENT}\n")
		endif()
		if(EXISTS "${__I_PACKAGE}/gradle.properties")
			file(READ "${__I_PACKAGE}/gradle.properties" __O_CONTENT)
			string(APPEND __O_TEXT "${__O_CONTENT}\n")
		endif()
		string(REGEX REPLACE "//[^\n]*" "" __O_TEXT "${__O_TEXT}")

		if(__O_${__O_KEY}_GRADLE AND NOT __O_APPLIED)
			message(FATAL_ERROR
				"${__O_FUNCTION_NAME}: ${__O_BUILD_GRADLE} does not apply the library Gradle "
				"scripts (${__O_${__O_KEY}_GRADLE}): add at its end the line\n"
				"  apply from: 'aandroid.gradle'\n"
				"(a package without build.gradle: copy Qt's template build.gradle into it first)"
			)
		endif()
		if(__O_${__O_KEY}_KOTLIN AND NOT __O_TEXT MATCHES "kotlin")
			message(WARNING
				"${__O_FUNCTION_NAME}: Kotlin sources are linked into ${__I_PACKAGE}/src but no "
				"Gradle script of the package applies the Kotlin Android plugin "
				"(Qt's build.gradle does not): they are not compiled"
			)
		endif()
		if(__O_${__O_KEY}_AIDL AND NOT __O_TEXT MATCHES "aidl[ \t]*=?[ \t]*true")
			message(WARNING
				"${__O_FUNCTION_NAME}: AIDL files are linked into ${__I_PACKAGE}/aidl but no "
				"Gradle script of the package enables android.buildFeatures.aidl "
				"(off by default since AGP 8): they are not compiled"
			)
		endif()

	endforeach()

	# .gitignore of every package: its links, aandroid/ as one folder
	foreach(__I_PACKAGE IN LISTS __O_PACKAGES)
		string(LENGTH "${__I_PACKAGE}/" __O_LENGTH)
		set(__O_CONTENT "/aandroid.gradle\n/aandroid/\n")
		foreach(__I_LINK IN LISTS __O_LINKS)
			string(FIND "${__I_LINK}" "${__I_PACKAGE}/" __O_INDEX)
			if(NOT __O_INDEX EQUAL 0)
				continue()
			endif()
			string(SUBSTRING "${__I_LINK}" ${__O_LENGTH} -1 __O_LINK)
			if(__O_LINK STREQUAL "aandroid.gradle" OR __O_LINK MATCHES "^aandroid/")
				continue()
			endif()
			# Pattern characters escaped
			string(REPLACE "\\" "\\\\" __O_LINK "${__O_LINK}")
			string(REPLACE "*" "\\*" __O_LINK "${__O_LINK}")
			string(REPLACE "?" "\\?" __O_LINK "${__O_LINK}")
			string(REPLACE "[" "\\[" __O_LINK "${__O_LINK}")
			string(APPEND __O_CONTENT "/${__O_LINK}\n")
		endforeach()
		fAndroidGitIgnoreHandler(PACKAGE "${__I_PACKAGE}" CONTENT "${__O_CONTENT}")
	endforeach()

	# Packages of an earlier configuration no longer used: block removed
	set(__O_PACKAGES_RECORD "${CMAKE_BINARY_DIR}/AAndroid/packages.txt")
	if(EXISTS "${__O_PACKAGES_RECORD}")
		file(STRINGS "${__O_PACKAGES_RECORD}" __O_OLD_PACKAGES)
		foreach(__I_PACKAGE IN LISTS __O_OLD_PACKAGES)
			if(NOT __I_PACKAGE IN_LIST __O_PACKAGES AND IS_DIRECTORY "${__I_PACKAGE}")
				fAndroidGitIgnoreHandler(PACKAGE "${__I_PACKAGE}" CONTENT "")
			endif()
		endforeach()
	endif()
	list(JOIN __O_PACKAGES "\n" __O_RECORD_CONTENT)
	file(WRITE "${__O_PACKAGES_RECORD}" "${__O_RECORD_CONTENT}\n")

	list(JOIN __O_LINKS "\n" __O_RECORD_CONTENT)
	file(WRITE "${__O_RECORD}" "${__O_RECORD_CONTENT}\n")

	foreach(__I_LIBRARY IN LISTS __O_LIBRARIES)
		if(NOT __I_LIBRARY IN_LIST __O_USED)
			message(WARNING
				"${__O_FUNCTION_NAME}: no target with QT_ANDROID_PACKAGE_SOURCE_DIR links "
				"${__I_LIBRARY}, its Android parts are not in any package"
			)
		endif()
	endforeach()

endfunction()
