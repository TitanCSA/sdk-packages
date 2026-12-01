cmake_minimum_required(VERSION 3.20)
project(InterceptorRead VERSION 1.0.11.26 LANGUAGES CXX)

if(NOT WIN32 OR NOT MSVC OR NOT CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL "x64")
    message(FATAL_ERROR "InterceptorRead requires Visual Studio C++ for Windows x64.")
endif()

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(InterceptorReadSDK STATIC InterceptorRead/InterceptorRead.cpp)
add_library(InterceptorRead::SDK ALIAS InterceptorReadSDK)
set_target_properties(InterceptorReadSDK PROPERTIES EXPORT_NAME SDK)
target_compile_features(InterceptorReadSDK PUBLIC cxx_std_17)
target_compile_definitions(InterceptorReadSDK PRIVATE UNICODE _UNICODE NOMINMAX)
target_include_directories(InterceptorReadSDK PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/InterceptorRead>"
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>"
)

set(config_dir "${CMAKE_INSTALL_LIBDIR}/cmake/InterceptorRead")
install(TARGETS InterceptorReadSDK EXPORT InterceptorReadTargets)
install(FILES InterceptorRead/InterceptorRead.h DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
install(FILES LICENSE DESTINATION "${CMAKE_INSTALL_DATADIR}/InterceptorRead")
install(EXPORT InterceptorReadTargets NAMESPACE InterceptorRead:: DESTINATION "${config_dir}")

write_basic_package_version_file(InterceptorReadConfigVersion.cmake
    VERSION "${PROJECT_VERSION}" COMPATIBILITY ExactVersion)
install(FILES InterceptorReadConfig.cmake
    "${CMAKE_CURRENT_BINARY_DIR}/InterceptorReadConfigVersion.cmake"
    DESTINATION "${config_dir}")
