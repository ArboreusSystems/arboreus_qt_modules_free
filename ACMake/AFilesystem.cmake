include_guard(GLOBAL)


# ----------------------------------------
# @fName fFileSystemTest
# @description Print message for testing module availability
# @stdout noreturn
# @stderr noreturn

function(fFileSystemTest)

    message(STATUS "AFilesystem module available")

endfunction()


# ----------------------------------------
# @fName fCreateSymlink
# @description Creates a symbolic link LINK pointing to TARGET.
#  The link stores a relative path (e.g. "../../Lib/file") computed from the
#  link's directory to the target. Missing parent directories of the link are
#  created. A symlink already existing at LINK (previously created) is removed
#  before the new one is created. A real file or directory at LINK is never
#  removed: configuration stops with an error instead.
#
#  Usage:
#
#   fCreateSymlink(
#   	TARGET <existing file or directory>
#   	LINK <symlink path>
#   )
#
# @arg TARGET Path of the existing file or directory to link to
#  (absolute, or relative to CMAKE_CURRENT_SOURCE_DIR)
# @arg LINK Path of the symlink to create
#  (absolute, or relative to CMAKE_CURRENT_SOURCE_DIR)
# @stdout STATUS message with the created link
# @stderr FATAL_ERROR if an argument is missing or unknown, the target is missing,
#  LINK is not a symlink, or creation fails

function(fCreateSymlink)

	set(__O_FUNCTION_NAME "fCreateSymlink")

	cmake_parse_arguments(PARSE_ARGV 0 IN
		""
		"TARGET;LINK"
		""
	)
	if(IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${IN_UNPARSED_ARGUMENTS}")
	endif()

	foreach(__I_ARGUMENT IN ITEMS TARGET LINK)
		if(NOT IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	get_filename_component(__O_TARGET "${IN_TARGET}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
	get_filename_component(__O_LINK "${IN_LINK}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
	get_filename_component(__O_LINK_DIR "${__O_LINK}" DIRECTORY)

	if(NOT EXISTS "${__O_TARGET}" AND NOT IS_SYMLINK "${__O_TARGET}")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target does not exist: ${__O_TARGET}")
	endif()

	if(IS_SYMLINK "${__O_LINK}")
		file(REMOVE "${__O_LINK}")
		if(IS_SYMLINK "${__O_LINK}")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: can't remove existing symlink: ${__O_LINK}")
		endif()
	elseif(EXISTS "${__O_LINK}")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: path exists and is not a symlink, not removing it: ${__O_LINK}")
	endif()

	file(MAKE_DIRECTORY "${__O_LINK_DIR}")
	file(RELATIVE_PATH __O_RELATIVE "${__O_LINK_DIR}" "${__O_TARGET}")

	file(CREATE_LINK "${__O_RELATIVE}" "${__O_LINK}" RESULT __O_RESULT SYMBOLIC)
	if(NOT __O_RESULT EQUAL 0)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: can't create symlink ${__O_LINK} -> ${__O_RELATIVE}: ${__O_RESULT}")
	endif()

	message(STATUS "Created symlink: ${__O_LINK} -> ${__O_RELATIVE}")

endfunction()


# ----------------------------------------
# @fName fCreateSymlinksForTarget
# @description Creates symlinks for every file or directory a library declares
#  in its target properties. The library sets two properties on its target:
#  a base directory property (absolute base directory of the files), and
#  a files property (list of paths relative to that base directory).
#  For each path P a symlink DESTINATION/P -> <base dir>/P is created
#  with fCreateSymlink (relative "../../" path, previously created symlink
#  removed first, missing parent directories created).
#
#  Usage:
#
#   fCreateSymlinksForTarget(
#   	TARGET <library target>
#   	BASE_DIR <base directory property name>
#   	FILES <relative paths list property name>
#   	DESTINATION <directory>
#   )
#
# @arg TARGET Library target that declares the files
# @arg BASE_DIR Name of the target property holding the base directory
# @arg FILES Name of the target property holding the relative paths list
# @arg DESTINATION Directory to create the symlinks in
#  (absolute, or relative to CMAKE_CURRENT_SOURCE_DIR)
# @stdout STATUS message for every created link
# @stderr FATAL_ERROR if an argument, the target or a property is missing,
#  a path is absolute, or fCreateSymlink fails

function(fCreateSymlinksForTarget)

	set(__O_FUNCTION_NAME "fCreateSymlinksForTarget")

	cmake_parse_arguments(PARSE_ARGV 0 IN
		""
		"TARGET;BASE_DIR;FILES;DESTINATION"
		""
	)

	if(IN_UNPARSED_ARGUMENTS)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: unknown arguments: ${IN_UNPARSED_ARGUMENTS}")
	endif()

	foreach(__I_ARGUMENT IN ITEMS TARGET BASE_DIR FILES DESTINATION)
		if(NOT IN_${__I_ARGUMENT})
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: missing argument ${__I_ARGUMENT}")
		endif()
	endforeach()

	if(NOT TARGET "${IN_TARGET}")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: no such target: ${IN_TARGET}")
	endif()

	get_target_property(__O_BASE_DIR "${IN_TARGET}" "${IN_BASE_DIR}")
	if(__O_BASE_DIR STREQUAL "__O_BASE_DIR-NOTFOUND" OR NOT __O_BASE_DIR)
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target ${IN_TARGET} has no property ${IN_BASE_DIR}")
	endif()

	get_target_property(__O_FILES "${IN_TARGET}" "${IN_FILES}")
	if(__O_FILES STREQUAL "__O_FILES-NOTFOUND")
		message(FATAL_ERROR "${__O_FUNCTION_NAME}: target ${IN_TARGET} has no property ${IN_FILES}")
	endif()

	cmake_path(ABSOLUTE_PATH IN_DESTINATION BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE __O_DESTINATION_DIR)

	foreach(__I_FILE IN LISTS __O_FILES)

		if(IS_ABSOLUTE "${__I_FILE}")
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: path must be relative to ${IN_BASE_DIR}: ${__I_FILE}")
		endif()

		cmake_path(ABSOLUTE_PATH __I_FILE BASE_DIRECTORY "${__O_DESTINATION_DIR}" NORMALIZE OUTPUT_VARIABLE __O_RESOLVED_LINK)
		cmake_path(IS_PREFIX __O_DESTINATION_DIR "${__O_RESOLVED_LINK}" NORMALIZE __O_IS_WITHIN_DEST)
		if(NOT __O_IS_WITHIN_DEST OR __O_RESOLVED_LINK STREQUAL __O_DESTINATION_DIR)
			message(FATAL_ERROR "${__O_FUNCTION_NAME}: path escapes destination directory: ${__I_FILE}")
		endif()

		fCreateSymlink(
			TARGET "${__O_BASE_DIR}/${__I_FILE}"
			LINK "${__O_DESTINATION_DIR}/${__I_FILE}"
		)

	endforeach()

endfunction()
