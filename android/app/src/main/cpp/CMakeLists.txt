cmake_minimum_required(VERSION 3.22.1)
project(neon_strike LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# raylib's Android backend uses NativeActivity and OpenGL ES.
set(PLATFORM "Android" CACHE STRING "" FORCE)
set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(GLFW_BUILD_X11 ON CACHE BOOL "" FORCE)
set(GLFW_BUILD_WAYLAND ON CACHE BOOL "" FORCE)
set(WITH_PIC ON CACHE BOOL "" FORCE)

include(FetchContent)
FetchContent_Declare(raylib
    GIT_REPOSITORY https://github.com/raysan5/raylib.git
    GIT_TAG 5.5
    GIT_SHALLOW TRUE
)
FetchContent_MakeAvailable(raylib)

get_filename_component(REPO_ROOT "${CMAKE_CURRENT_LIST_DIR}/../../../../.." ABSOLUTE)

add_library(neon_strike SHARED
    "${REPO_ROOT}/src/main.cpp"
    "${REPO_ROOT}/src/android_main.cpp"
    "${REPO_ROOT}/src/object_loader.cpp"
)
target_include_directories(neon_strike PRIVATE "${REPO_ROOT}/src")
target_compile_definitions(neon_strike PRIVATE NEON_ANDROID)
target_compile_options(neon_strike PRIVATE -Wall -Wextra -Wpedantic)
target_link_libraries(neon_strike PRIVATE raylib android log EGL GLESv2 OpenSLES)
