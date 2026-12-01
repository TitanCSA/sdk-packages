cmake_minimum_required(VERSION 3.20)
project(InterceptorReadC LANGUAGES CXX)

if(NOT WIN32 OR NOT MSVC OR NOT CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL "x64")
    message(FATAL_ERROR "InterceptorReadC requires Visual Studio C++ for Windows x64.")
endif()

set(READ_SDK_DIR "" CACHE PATH "Directory containing the matching demo InterceptorRead.cpp and InterceptorRead.h")
add_library(InterceptorReadC SHARED InterceptorReadC.cpp "${READ_SDK_DIR}/InterceptorRead.cpp")
set_property(TARGET InterceptorReadC PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
target_include_directories(InterceptorReadC PRIVATE "${READ_SDK_DIR}")
target_compile_features(InterceptorReadC PRIVATE cxx_std_17)
target_compile_definitions(InterceptorReadC PRIVATE INTERCEPTOR_READ_C_EXPORTS UNICODE _UNICODE NOMINMAX)
