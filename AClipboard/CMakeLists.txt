cmake_minimum_required(VERSION 3.30)


## ----------------------------------------
## Global settings

set(A_NAME_TARGET AClipboard)
set(A_PREFIX A_${A_NAME_TARGET})


## ----------------------------------------
## Project settings

project(${A_NAME_TARGET} LANGUAGES CXX)

set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(A_OPTION_USING_PCH "${A_NAME_TARGET} using PCH support" ON)


## ----------------------------------------
## Library variables

set(${A_PREFIX}_DIR_ROOT ${CMAKE_CURRENT_SOURCE_DIR})

set(${A_PREFIX}_SOURCES)
set(${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC)
set(${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PRIVATE)
set(${A_PREFIX}_SOURCES_HEADERS)
set(${A_PREFIX}_SOURCES_CPP)
set(${A_PREFIX}_SOURCES_RESOURCES)

set(${A_PREFIX}_INCLUDE_DIR_PUBLIC)
set(${A_PREFIX}_INCLUDE_DIR_PRIVATE)

set(${A_PREFIX}_TARGET_PROPERTIES)


## ----------------------------------------
## Library sources

set(${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC
	${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC}
	aclipboard_pch.h
)

set(${A_PREFIX}_SOURCES_HEADERS
	${${A_PREFIX}_SOURCES_HEADERS}
	aclipboardconfig.h
	aclipboard_private.h
	aclipboard.h
	Driver/aclipboarddriver.h
)

set(${A_PREFIX}_SOURCES_CPP
	${${A_PREFIX}_SOURCES_CPP}
	aclipboard.cpp
	Driver/aclipboarddriver.cpp
)

if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "Darwin")

	set(${A_PREFIX}_SOURCES_MACOS_HEADERS
		Driver/MacOS/aclipboarddrivermacos.h
	)

	set(${A_PREFIX}_SOURCES_MACOS_CPP
		Driver/MacOS/aclipboarddrivermacos.cpp
	)

	set(${A_PREFIX}_SOURCES_SWIFT
		${${A_PREFIX}_DIR_ROOT}/Driver/MacOS/aclipboarddrivermacos.swift
	)

	set(${A_PREFIX}_SOURCES
		${${A_PREFIX}_SOURCES}
		${${A_PREFIX}_SOURCES_MACOS_HEADERS}
		${${A_PREFIX}_SOURCES_MACOS_CPP}
	)

	set(${A_PREFIX}_INCLUDE_DIR_PRIVATE
		${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
		${${A_PREFIX}_DIR_ROOT}/Driver/MacOS
	)

	set(${A_PREFIX}_TARGET_PROPERTIES
		${${A_PREFIX}_TARGET_PROPERTIES}
		A_SWIFT_SOURCES ${${A_PREFIX}_SOURCES_SWIFT}
	)

elseif(IOS)

	set(${A_PREFIX}_SOURCES_IOS_HEADERS
		Driver/IOS/aclipboarddriverios.h
	)

	set(${A_PREFIX}_SOURCES_IOS_CPP
		Driver/IOS/aclipboarddriverios.cpp
	)

	set(${A_PREFIX}_SOURCES_SWIFT
		${${A_PREFIX}_DIR_ROOT}/Driver/IOS/aclipboarddriverios.swift
	)

	set(${A_PREFIX}_SOURCES
		${${A_PREFIX}_SOURCES}
		${${A_PREFIX}_SOURCES_IOS_HEADERS}
		${${A_PREFIX}_SOURCES_IOS_CPP}
	)

	set(${A_PREFIX}_INCLUDE_DIR_PRIVATE
		${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
		${${A_PREFIX}_DIR_ROOT}/Driver/IOS
	)

	set(${A_PREFIX}_TARGET_PROPERTIES
		${${A_PREFIX}_TARGET_PROPERTIES}
		A_SWIFT_SOURCES ${${A_PREFIX}_SOURCES_SWIFT}
	)

elseif(ANDROID)

	set(${A_PREFIX}_SOURCES_ANDROID_HEADERS
		Driver/Android/aclipboarddriverandroid.h
	)

	set(${A_PREFIX}_SOURCES_ANDROID_CPP
		Driver/Android/aclipboarddriverandroid.cpp
	)

	set(${A_PREFIX}_ANDROID_JAVA_DIR Driver/Android/Java)
	set(${A_PREFIX}_ANDROID_MANIFEST Driver/Android/AndroidManifest.xml)
	set(${A_PREFIX}_ANDROID_PROGUARD Driver/Android/consumer-rules.pro)

	set(${A_PREFIX}_SOURCES
		${${A_PREFIX}_SOURCES}
		${${A_PREFIX}_SOURCES_ANDROID_HEADERS}
		${${A_PREFIX}_SOURCES_ANDROID_CPP}
	)

	set(${A_PREFIX}_INCLUDE_DIR_PRIVATE
		${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
		${${A_PREFIX}_DIR_ROOT}/Driver/Android
	)

endif()

set(${A_PREFIX}_SOURCES
	${${A_PREFIX}_SOURCES}
	${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PRIVATE}
	${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC}
	${${A_PREFIX}_SOURCES_HEADERS}
	${${A_PREFIX}_SOURCES_CPP}
	${${A_PREFIX}_SOURCES_RESOURCES}
)

set(${A_PREFIX}_INCLUDE_DIR_PUBLIC
	${${A_PREFIX}_INCLUDE_DIR_PUBLIC}
	${${A_PREFIX}_DIR_ROOT}
)

set(${A_PREFIX}_INCLUDE_DIR_PRIVATE
	${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
	${${A_PREFIX}_DIR_ROOT}/Driver
)


## ----------------------------------------
## Qt settings

find_package(Qt6 REQUIRED COMPONENTS Core Gui)

qt_standard_project_setup(REQUIRES 6.8)
qt_add_library(${A_NAME_TARGET} STATIC ${${A_PREFIX}_SOURCES})

if(${A_PREFIX}_TARGET_PROPERTIES)
	set_target_properties(${A_NAME_TARGET} PROPERTIES ${${A_PREFIX}_TARGET_PROPERTIES})
endif()

target_link_libraries(${A_NAME_TARGET}
	PUBLIC
		Qt6::Core
		Qt6::Gui
		ALogger
)

target_compile_definitions(${A_NAME_TARGET}
	PRIVATE
		ACLIPBOARD_LIBRARY
)

target_include_directories(${A_NAME_TARGET}
	PUBLIC ${${A_PREFIX}_INCLUDE_DIR_PUBLIC}
	PRIVATE ${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
)

if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "Darwin")

	fAddSwiftLibrary(
		TARGET ${A_NAME_TARGET}
		SOURCES ${${A_PREFIX}_SOURCES_SWIFT}
	)

	target_link_libraries(${A_NAME_TARGET}
		PRIVATE
			"-framework Foundation"
			"-framework AppKit"
	)

endif()

if(IOS)

	fAddSwiftLibrary(
		TARGET ${A_NAME_TARGET}
		SOURCES ${${A_PREFIX}_SOURCES_SWIFT}
	)

	target_link_libraries(${A_NAME_TARGET}
		PRIVATE
			"-framework Foundation"
			"-framework UIKit"
	)

endif()

if(ANDROID)

	fAddAndroidLibrary(
		TARGET ${A_NAME_TARGET}
		JAVA_DIR ${${A_PREFIX}_ANDROID_JAVA_DIR}
		MANIFEST ${${A_PREFIX}_ANDROID_MANIFEST}
		PROGUARD ${${A_PREFIX}_ANDROID_PROGUARD}
	)

	file(GLOB_RECURSE ${A_PREFIX}_SOURCES_ANDROID_IDE CONFIGURE_DEPENDS Driver/Android/*)
	list(FILTER ${A_PREFIX}_SOURCES_ANDROID_IDE EXCLUDE REGEX "/[.]|[.](cpp|h)$")
	target_sources(${A_NAME_TARGET} PRIVATE ${${A_PREFIX}_SOURCES_ANDROID_IDE})
	set_source_files_properties(${${A_PREFIX}_SOURCES_ANDROID_IDE} PROPERTIES HEADER_FILE_ONLY ON)

endif()


## ----------------------------------------
## Precompiled headers settings

if(${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PRIVATE OR ${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC)
	if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.16 AND A_OPTION_USING_PCH)
		message(STATUS "Using PCH for ${A_NAME_TARGET}")
		target_precompile_headers(${A_NAME_TARGET}
			PRIVATE ${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PRIVATE}
			PUBLIC ${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC}
		)
		set(CMAKE_PCH_INSTANTIATE_TEMPLATES ON)
	else()
		message(STATUS "No PCH for ${A_NAME_TARGET}")
	endif()
endif()
