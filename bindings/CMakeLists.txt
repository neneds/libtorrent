if (python-bindings)
	add_subdirectory(python)
endif()

# Optional C API used by Swift / ObjC clients (Vidora).
option(c-bindings "build C language bindings" OFF)

if (c-bindings)
	add_library(torrent-rasterbar-c STATIC
		c/src/library.cpp
		c/src/settings.cpp
	)
	add_library(LibtorrentRasterbar::torrent-rasterbar-c ALIAS torrent-rasterbar-c)

	target_compile_definitions(torrent-rasterbar-c
		PRIVATE LIBTORRENT_C_BUILDING_LIBRARY
	)
	target_include_directories(torrent-rasterbar-c
		PUBLIC
			$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/c/include>
			$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
	)
	target_link_libraries(torrent-rasterbar-c
		PUBLIC torrent-rasterbar
	)
	target_compile_features(torrent-rasterbar-c PUBLIC cxx_std_17)

	install(TARGETS torrent-rasterbar-c
		EXPORT LibtorrentRasterbarTargets
		ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
		LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
	)
	install(DIRECTORY c/include/
		DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
		FILES_MATCHING PATTERN "*.h"
	)
endif()
