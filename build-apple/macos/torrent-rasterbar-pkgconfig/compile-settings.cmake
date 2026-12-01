set(_TARGET_INTERFACE_LINK_LIBRARIES "-framework CoreFoundation;-framework SystemConfiguration;/opt/homebrew/lib/libssl.dylib;/opt/homebrew/lib/libcrypto.dylib")
set(_TARGET_INTERFACE_COMPILE_OPTIONS "-fexceptions")
set(_TARGET_INTERFACE_INCLUDE_DIRS "$<0:/Users/dennismerli/Documents/Projects/libtorrent/include>;${CMAKE_INSTALL_PREFIX}/$<1:include>;/opt/homebrew/include")
set(_TARGET_INTERFACE_DEFINITIONS "$<$<CONFIG:Debug>:TORRENT_USE_ASSERTS>;BOOST_ASIO_NO_DEPRECATED;BOOST_SYSTEM_USE_UTF8;TORRENT_ABI_VERSION=2;TORRENT_USE_RTC=0;TORRENT_USE_OPENSSL;TORRENT_USE_LIBCRYPTO;TORRENT_SSL_PEERS;OPENSSL_NO_SSL2;OPENSSL_NO_SSL3;OPENSSL_NO_TLS1;OPENSSL_NO_TLS1_1;OPENSSL_NO_DTLS1")
set(_TARGET_OUTPUT_NAME "torrent-rasterbar")

set(_INSTALL_LIBDIR "lib")
set(_INSTALL_INCLUDEDIR "include")
set(_SHARED_LIBRARY_PREFIX "lib")

set(_PROJECT_NAME "libtorrent")
set(_PROJECT_DESCRIPTION "Bittorrent library")
set(_PROJECT_VERSION "2.1.1")
