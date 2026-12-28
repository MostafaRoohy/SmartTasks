cmake_minimum_required(VERSION 3.16)

project(smarttasks_tests LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick Test)

add_executable(tasktools_test runner.cpp)
target_link_libraries(tasktools_test PRIVATE Qt6::Core Qt6::Gui Qt6::Qml)

add_executable(mousehandler_wheel_test tst_mousehandler_wheel.cpp)
target_link_libraries(mousehandler_wheel_test PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Test
)
