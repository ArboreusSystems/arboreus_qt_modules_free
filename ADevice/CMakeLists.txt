cmake_minimum_required(VERSION 3.30)


## ----------------------------------------
## Global settings

set(A_NAME_TARGET ADevice)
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
	adevice_pch.h
)

set(${A_PREFIX}_SOURCES_HEADERS
	${${A_PREFIX}_SOURCES_HEADERS}
	adevice.h
	adevice_private.h
	adeviceconfig.h
	adevicedatamodels.h
	adevicemetatypes.h
	Keyboard/akeyboard.h
	Driver/adevicedriver.h
	Enums/aenumdevicetype.h
	Enums/aenumplatform.h
	Enums/aenumstatusbarstyle.h
)

set(${A_PREFIX}_SOURCES_CPP
	${${A_PREFIX}_SOURCES_CPP}
	adevice.cpp
	adevicemetatypes.cpp
	Keyboard/akeyboard.cpp
	Driver/adevicedriver.cpp
)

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
	${${A_PREFIX}_DIR_ROOT}/Enums
	${${A_PREFIX}_DIR_ROOT}/Keyboard
)

set(${A_PREFIX}_INCLUDE_DIR_PRIVATE
	${${A_PREFIX}_INCLUDE_DIR_PRIVATE}
	${${A_PREFIX}_DIR_ROOT}/Driver
)


## ----------------------------------------
## Platforms settings

if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "Darwin")

	set(${A_PREFIX}_SOURCES_MACOS_HEADERS
		Driver/MacOS/adevicedrivermacos.h
	)

	set(${A_PREFIX}_SOURCES_MACOS_CPP
		Driver/MacOS/adevicedrivermacos.cpp
	)

	set(${A_PREFIX}_SOURCES_SWIFT
		${${A_PREFIX}_DIR_ROOT}/Driver/MacOS/adevicedrivermacos.swift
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

endif()

if(IOS)

	set(${A_PREFIX}_SOURCES_IOS_HEADERS
		Driver/IOS/adevicedriverios.h
	)

	set(${A_PREFIX}_SOURCES_IOS_CPP
		Driver/IOS/adevicedriverios.cpp
	)

	set(${A_PREFIX}_SOURCES_SWIFT
		${${A_PREFIX}_DIR_ROOT}/Driver/IOS/adevicedriverios.swift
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

endif()

if(ANDROID)

	set(QT_FORCE_CMP0156_TO_VALUE NEW)

	set(${A_PREFIX}_SOURCES_ANDROID_HEADERS
		Driver/Android/adevicedriverandroid.h
	)

	set(${A_PREFIX}_SOURCES_ANDROID_CPP
		Driver/Android/adevicedriverandroid.cpp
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


## ----------------------------------------
## Qt settings


find_package(Qt6 REQUIRED COMPONENTS Quick)

qt_standard_project_setup(REQUIRES 6.8)
qt_add_library(${A_NAME_TARGET} STATIC ${${A_PREFIX}_SOURCES})

if(${A_PREFIX}_TARGET_PROPERTIES)
	set_target_properties(${A_NAME_TARGET} PROPERTIES ${${A_PREFIX}_TARGET_PROPERTIES})
endif()

target_link_libraries(${A_NAME_TARGET}
	PRIVATE
		Qt6::Quick
	PUBLIC
		ALogger
)

target_compile_definitions(${A_NAME_TARGET}
	PRIVATE
		ADEVICE_LIBRARY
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
			"-framework IOKit"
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

if(
	NOT ${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PRIVATE} EQUAL "" OR
	NOT ${${A_PREFIX}_SOURCES_PRECOMPILED_HEADERS_PUBLIC} EQUAL ""
)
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
