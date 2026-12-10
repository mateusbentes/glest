cmake_minimum_required(VERSION 3.16)
project(glest LANGUAGES C CXX)

# Glest 3.2.1 is C++98-era code, but xerces-c 3.x needs C++11 (XMLCh = char16_t).
# C++11 still accepts `register` (deprecated warning only), so it is the sweet spot.
if(NOT DEFINED CMAKE_CXX_STANDARD)
	set(CMAKE_CXX_STANDARD 11)
endif()
set(CMAKE_CXX_STANDARD_REQUIRED OFF)
set(CMAKE_CXX_EXTENSIONS ON)

# Game root is the parent of mk/ (this file lives in mk/). Binaries land there,
# next to data/, techs/, etc., like a normal game install.
set(GLEST_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/..")
set(GLEST_SRC "${GLEST_ROOT}/source")
set(GLEST_VERSION "3.2.1")

# ---------------------------------------------------------------- shared_lib
file(GLOB_RECURSE SHARED_SOURCES CONFIGURE_DEPENDS
	"${GLEST_SRC}/shared_lib/sources/*.cpp")
if(WIN32)
	list(FILTER SHARED_SOURCES EXCLUDE REGEX "/(platform/posix|platform/sdl|sound/openal|graphics/gl)/")
else()
	list(FILTER SHARED_SOURCES EXCLUDE REGEX "/(platform/win32|sound/ds8|graphics/d3d9)/")
endif()

add_library(glestlib STATIC ${SHARED_SOURCES})

# The original Jam build adds these include subdirs (LIB_DIRS in mk/linux/Jamfile).
if(WIN32)
	set(GLEST_LIB_DIRS platform/win32 sound sound/ds8 graphics graphics/d3d9 util xml lua)
else()
	set(GLEST_LIB_DIRS platform/sdl platform/posix sound sound/openal graphics graphics/gl util xml lua)
endif()
foreach(d ${GLEST_LIB_DIRS})
	list(APPEND SHARED_INCLUDE_DIRS "${GLEST_SRC}/shared_lib/include/${d}")
endforeach()
target_include_directories(glestlib PUBLIC
	"${GLEST_SRC}/shared_lib/include"
	${SHARED_INCLUDE_DIRS}
)

# ---------------------------------------------------------------- dependencies
find_package(Threads REQUIRED)
find_package(OpenGL REQUIRED)
find_library(GLU_LIBRARY NAMES GLU glu32 REQUIRED)
find_package(X11) # GLX on Linux
find_package(XercesC REQUIRED)

find_path(SDL_INCLUDE_DIR SDL.h PATH_SUFFIXES SDL REQUIRED)
find_library(SDL_LIBRARY NAMES SDL SDL-1.2 REQUIRED)

find_path(VORBIS_INCLUDE_DIR vorbis/vorbisfile.h REQUIRED)
find_library(VORBIS_LIBRARY NAMES vorbis REQUIRED)
find_library(VORBISFILE_LIBRARY NAMES vorbisfile REQUIRED)
find_library(OGG_LIBRARY NAMES ogg REQUIRED)

find_package(OpenAL REQUIRED)

find_path(LUA_INCLUDE_DIR lua.hpp PATH_SUFFIXES lua5.1 lua51 lua REQUIRED)
find_library(LUA_LIBRARY NAMES lua5.1 lua REQUIRED)
# Debian/Ubuntu split lua headers across a multiarch dir (lua5.1-deb-multiarch.h)
find_path(LUA_MULTIARCH_INCLUDE_DIR lua5.1-deb-multiarch.h
	HINTS "${LUA_INCLUDE_DIR}/.." PATH_SUFFIXES ${CMAKE_LIBRARY_ARCHITECTURE} x86_64-linux-gnu)
if(LUA_MULTIARCH_INCLUDE_DIR)
	list(APPEND LUA_INCLUDE_DIRS_EXTRA "${LUA_MULTIARCH_INCLUDE_DIR}")
endif()

if(NOT WIN32)
	# Defines the original autoconf build (configure.ac) generated on Linux
	target_compile_definitions(glestlib PUBLIC
		USE_SDL
		USE_POSIX_SOCKETS
		HAVE_GLOB_H
		HAVE_SYS_IOCTL_H
	)
	if(X11_FOUND)
		target_compile_definitions(glestlib PUBLIC X11_AVAILABLE=1)
	endif()
endif()

set(GLEST_DEP_LIBS
	${SDL_LIBRARY}
	OpenGL::GL
	${GLU_LIBRARY}
	XercesC::XercesC
	${VORBISFILE_LIBRARY}
	${VORBIS_LIBRARY}
	${OGG_LIBRARY}
	${OPENAL_LIBRARY}
	${LUA_LIBRARY}
)
if(X11_FOUND)
	list(APPEND GLEST_DEP_LIBS ${X11_LIBRARIES})
endif()
target_include_directories(glestlib PUBLIC
	${SDL_INCLUDE_DIR} ${VORBIS_INCLUDE_DIR} ${LUA_INCLUDE_DIR} ${LUA_INCLUDE_DIRS_EXTRA}
	${OPENAL_INCLUDE_DIR}
)
if(X11_FOUND)
	target_include_directories(glestlib PUBLIC ${X11_INCLUDE_DIR})
endif()
target_link_libraries(glestlib PUBLIC ${GLEST_DEP_LIBS} Threads::Threads)

# ---------------------------------------------------------------- game
file(GLOB_RECURSE GAME_SOURCES CONFIGURE_DEPENDS "${GLEST_SRC}/glest_game/*.cpp")

set(GLEST_GAME_DIRS . ai facilities game global graphics gui main menu network sound type_instances types world)
foreach(d ${GLEST_GAME_DIRS})
	list(APPEND GAME_INCLUDE_DIRS "${GLEST_SRC}/glest_game/${d}")
endforeach()

if(APPLE)
	add_executable(glest MACOSX_BUNDLE ${GAME_SOURCES})
else()
	add_executable(glest ${GAME_SOURCES})
endif()

target_include_directories(glest PRIVATE ${GAME_INCLUDE_DIRS})
target_link_libraries(glest PRIVATE glestlib)

# Executable lands at the game root, next to the data (Linux: ELF "glest",
# Windows: glest.exe, macOS: glest.app bundle — data stays OUTSIDE the bundle).
set_target_properties(glest PROPERTIES
	RUNTIME_OUTPUT_DIRECTORY "${GLEST_ROOT}"
)

# ---------------------------------------------------------------- map editor (needs wxWidgets)
find_package(wxWidgets COMPONENTS gl core base)
if(wxWidgets_FOUND)
	file(GLOB_RECURSE EDITOR_GAME_SOURCES CONFIGURE_DEPENDS "${GLEST_SRC}/glest_game/*.cpp")
	# the game main() comes from wx IMPLEMENT_APP in the editor's own main.cpp
	list(FILTER EDITOR_GAME_SOURCES EXCLUDE REGEX "/glest_game/main/main\\.cpp$")
	file(GLOB EDITOR_SOURCES CONFIGURE_DEPENDS "${GLEST_SRC}/glest_map_editor/*.cpp")

	if(APPLE)
		# Single-bundle approach: glest.app contains BOTH executables
		# (Contents/MacOS/glest + Contents/MacOS/glest_editor). Finder/right-click
		# always launches CFBundleExecutable (glest); the editor is reachable from
		# Contents/MacOS/glest_editor (Terminal) — copied into the bundle below.
		add_executable(glest_editor ${EDITOR_SOURCES} ${EDITOR_GAME_SOURCES})
	else()
		add_executable(glest_editor ${EDITOR_SOURCES} ${EDITOR_GAME_SOURCES})
	endif()
	target_include_directories(glest_editor PRIVATE
		${GAME_INCLUDE_DIRS}
		"${GLEST_SRC}/glest_map_editor"
		${wxWidgets_INCLUDE_DIRS}
	)
	target_compile_definitions(glest_editor PRIVATE ${wxWidgets_DEFINITIONS})
	target_link_libraries(glest_editor PRIVATE glestlib ${wxWidgets_LIBRARIES})
	set_target_properties(glest_editor PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${GLEST_ROOT}")
	if(WIN32)
		target_sources(glest_editor PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/platforms/windows/resource.rc")
		set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/platforms/windows/resource.rc"
			PROPERTIES
				COMPILE_DEFINITIONS "GLEST_ICON_PATH=\"${GLEST_ROOT}/glest.ico\""
				OBJECT_DEPENDS "${GLEST_ROOT}/glest.ico"
		)
		target_compile_definitions(glest_editor PRIVATE WIN32)
	endif()
else()
	message(STATUS "wxWidgets not found: skipping glest_editor target")
endif()

# ---------------------------------------------------------------- platform packaging
if(WIN32)
	# Embed glest.ico into glest.exe
	target_sources(glest PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/platforms/windows/resource.rc")
	set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/platforms/windows/resource.rc"
		PROPERTIES
			COMPILE_DEFINITIONS "GLEST_ICON_PATH=\"${GLEST_ROOT}/glest.ico\""
			OBJECT_DEPENDS "${GLEST_ROOT}/glest.ico"
	)
	target_compile_definitions(glest PRIVATE WIN32)
elseif(APPLE)
	configure_file("${CMAKE_CURRENT_SOURCE_DIR}/platforms/macos/Info.plist.in"
		"${CMAKE_CURRENT_BINARY_DIR}/Info.plist" @ONLY)
	set_target_properties(glest PROPERTIES
		MACOSX_BUNDLE TRUE
		MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_BINARY_DIR}/Info.plist"
		MACOSX_BUNDLE_GUI_IDENTIFIER "org.glest.glest"
		MACOSX_BUNDLE_BUNDLE_NAME "Glest"
		MACOSX_BUNDLE_BUNDLE_VERSION "3.2.1"
		MACOSX_BUNDLE_SHORT_VERSION_STRING "3.2.1"
		MACOSX_BUNDLE_ICON_FILE "glest.icns"
	)
	# Icon only inside the bundle; game data is read from the folder next to glest.app.
	target_sources(glest PRIVATE "${GLEST_ROOT}/glest.icns")
	set_source_files_properties("${GLEST_ROOT}/glest.icns"
		PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
	# Ship the editor binary inside the same glest.app bundle.
	if(TARGET glest_editor)
		add_dependencies(glest glest_editor)
		add_custom_command(TARGET glest POST_BUILD
			COMMAND ${CMAKE_COMMAND} -E copy
				"$<TARGET_FILE:glest_editor>"
				"$<TARGET_BUNDLE_DIR:glest>/Contents/MacOS/glest_editor"
			COMMENT "Embedding glest_editor into glest.app/Contents/MacOS")
	endif()
else()
	# Linux: deps come from the system (see README); keep $ORIGIN for optional local libs.
	set_target_properties(glest PROPERTIES
		BUILD_RPATH "$ORIGIN"
		INSTALL_RPATH "$ORIGIN"
	)
endif()
