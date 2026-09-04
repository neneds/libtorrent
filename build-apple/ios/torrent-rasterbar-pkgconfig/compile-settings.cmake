set(_TARGET_INTERFACE_LINK_LIBRARIES "-framework CoreFoundation;-framework SystemConfiguration")
set(_TARGET_INTERFACE_COMPILE_OPTIONS "-fexceptions")
set(_TARGET_INTERFACE_INCLUDE_DIRS "$<0:/Users/denisemerlidecastro/Downloads/Code/libtorrent/include>;${CMAKE_INSTALL_PREFIX}/$<1:include>;/Users/denisemerlidecastro/Downloads/Code/videodown-rl/vendor/boost_1_86_0")
set(_TARGET_INTERFACE_DEFINITIONS "$<$<CONFIG:Debug>:TORRENT_USE_ASSERTS>;BOOST_ASIO_NO_DEPRECATED;BOOST_SYSTEM_USE_UTF8;TORRENT_ABI_VERSION=2;TORRENT_USE_RTC=0")
set(_TARGET_OUTPUT_NAME "torrent-rasterbar")

set(_INSTALL_LIBDIR "lib")
set(_INSTALL_INCLUDEDIR "include")
set(_SHARED_LIBRARY_PREFIX "lib")

set(_PROJECT_NAME "libtorrent")
set(_PROJECT_DESCRIPTION "Bittorrent library")
set(_PROJECT_VERSION "2.1.1")
