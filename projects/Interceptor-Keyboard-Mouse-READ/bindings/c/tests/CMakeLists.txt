cmake_minimum_required(VERSION 3.20)
project(ReadBridgeFixture LANGUAGES CXX)

add_library(InterceptorReadC SHARED fixture.cpp)
target_compile_definitions(InterceptorReadC PRIVATE INTERCEPTOR_READ_C_EXPORTS)
target_include_directories(InterceptorReadC PRIVATE ..)\n