# SPDX-License-Identifier: Apache-2.0
cmake_minimum_required(VERSION 3.28)

# Loads the kernel, the drivers of the selected board and the devicetree.
find_package(Zephyr REQUIRED HINTS $ENV{ZEPHYR_BASE})
project(smid LANGUAGES C)

target_sources(app PRIVATE src/main.c)
