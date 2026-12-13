include_guard(GLOBAL)


# ----------------------------------------
# @fName fCreateSymlink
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

    cmake_parse_arguments(PARSE_ARGV 0 IN "" "TARGET;LINK" "")
    if(IN_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "fCreateSymlink: unknown arguments: ${IN_UNPARSED_ARGUMENTS}")
    endif()

    foreach(I_ARGUMENT IN ITEMS TARGET LINK)
        if(NOT IN_${I_ARGUMENT})
            message(FATAL_ERROR "fCreateSymlink: missing argument ${I_ARGUMENT}")
        endif()
    endforeach()

    get_filename_component(O_TARGET "${IN_TARGET}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
    get_filename_component(O_LINK "${IN_LINK}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
    get_filename_component(O_LINK_DIR "${O_LINK}" DIRECTORY)

    if(NOT EXISTS "${O_TARGET}" AND NOT IS_SYMLINK "${O_TARGET}")
        message(FATAL_ERROR "fCreateSymlink: target does not exist: ${O_TARGET}")
    endif()

    if(IS_SYMLINK "${O_LINK}")
        file(REMOVE "${O_LINK}")
        if(IS_SYMLINK "${O_LINK}")
            message(FATAL_ERROR "fCreateSymlink: can't remove existing symlink: ${O_LINK}")
        endif()
    elseif(EXISTS "${O_LINK}")
        message(FATAL_ERROR "fCreateSymlink: path exists and is not a symlink, not removing it: ${O_LINK}")
    endif()

    file(MAKE_DIRECTORY "${O_LINK_DIR}")
    file(RELATIVE_PATH O_RELATIVE "${O_LINK_DIR}" "${O_TARGET}")

    file(CREATE_LINK "${O_RELATIVE}" "${O_LINK}" RESULT O_RESULT SYMBOLIC)
    if(NOT O_RESULT EQUAL 0)
        message(FATAL_ERROR "fCreateSymlink: can't create symlink ${O_LINK} -> ${O_RELATIVE}: ${O_RESULT}")
    endif()

    message(STATUS "Created symlink: ${O_LINK} -> ${O_RELATIVE}")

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

    cmake_parse_arguments(PARSE_ARGV 0 IN "" "TARGET;BASE_DIR;FILES;DESTINATION" "")

    if(IN_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "fCreateSymlinksForTarget: unknown arguments: ${IN_UNPARSED_ARGUMENTS}")
    endif()
    foreach(I_ARGUMENT IN ITEMS TARGET BASE_DIR FILES DESTINATION)
        if(NOT IN_${I_ARGUMENT})
            message(FATAL_ERROR "fCreateSymlinksForTarget: missing argument ${IN_ARGUMENT}")
        endif()
    endforeach()

    if(NOT TARGET "${IN_TARGET}")
        message(FATAL_ERROR "fCreateSymlinksForTarget: no such target: ${IN_TARGET}")
    endif()

    get_target_property(O_BASE_DIR ${IN_TARGET} "${IN_BASE_DIR}")
    if(O_BASE_DIR STREQUAL "O_BASE_DIR-NOTFOUND" OR NOT O_BASE_DIR)
        message(FATAL_ERROR "fCreateSymlinksForTarget: target ${IN_TARGET} has no property ${IN_BASE_DIR}")
    endif()

    get_target_property(O_FILES ${IN_TARGET} ${IN_FILES})
    if(O_FILES STREQUAL "O_FILES-NOTFOUND")
        message(FATAL_ERROR "fCreateSymlinksForTarget: target ${IN_TARGET} has no property ${IN_FILES}")
    endif()

    get_filename_component(O_DESTINATION_DIR "${IN_DESTINATION}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")

    foreach(O_FILE IN LISTS O_FILES)

        if(IS_ABSOLUTE "${O_FILE}")
            message(FATAL_ERROR "fCreateSymlinksForTarget: path must be relative to ${IN_BASE_DIR}: ${O_FILE}")
        endif()

        get_filename_component(O_RESOLVED_LINK "${O_DESTINATION_DIR}/${O_FILE}" ABSOLUTE)
        cmake_path(IS_PREFIX O_DESTINATION_DIR "${O_RESOLVED_LINK}" NORMALIZE O_IS_WITHIN_DEST)
        if(NOT O_IS_WITHIN_DEST)
            message(FATAL_ERROR "fCreateSymlinksForTarget: path escapes destination directory: ${O_FILE}")
        endif()

        fCreateSymlink(
            TARGET "${O_BASE_DIR}/${O_FILE}"
            LINK "${O_DESTINATION_DIR}/${O_FILE}"
        )

    endforeach()

endfunction()