cmake_minimum_required(VERSION 3.14)
project(fixture CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

include(FetchContent)
FetchContent_Declare(
  googletest
  URL https://github.com/google/googletest/archive/refs/tags/v1.15.2.tar.gz
  DOWNLOAD_EXTRACT_TIMESTAMP TRUE
)
FetchContent_MakeAvailable(googletest)

enable_testing()
add_executable(math_test math_test.cpp)
target_link_libraries(math_test GTest::gtest_main)
include(GoogleTest)
gtest_discover_tests(math_test)
