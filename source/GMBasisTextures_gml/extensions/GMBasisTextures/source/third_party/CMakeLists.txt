cmake_minimum_required(VERSION 3.18)

# =============================================================================
# third_party: the transcoder of Basis Universal 2.50 and Zstandard's decoder, unmodified (VERSION.txt).
#  - OBJECT libraries whose objects go straight into our library (EXT_MAIN_TARGET): static libraries (iOS) do not absorb
#    the static libraries they link.
#  - Other extensions may hold their own copy of these libraries, and on iOS all end in one program: the two C++ namespaces
#    get other names, and gmbasistextures_names.h gives the C names a prefix.
# =============================================================================

enable_language(C)
add_library(ext_third_party INTERFACE)

set(GMB_ROOT "${CMAKE_CURRENT_LIST_DIR}")
add_library(tp_basisu OBJECT "${GMB_ROOT}/transcoder/basisu_transcoder.cpp")
add_library(tp_zstddec OBJECT "${GMB_ROOT}/zstd/zstddeclib.c")
set(GMB_DEFS basist=gmb_basist basisu=gmb_basisu BASISD_SUPPORT_KTX2=1 BASISD_SUPPORT_KTX2_ZSTD=1
  BASISD_SUPPORT_ATC=0 BASISD_SUPPORT_PVRTC1=0 BASISD_SUPPORT_PVRTC2=0 BASISD_SUPPORT_FXT1=0 BASISD_SUPPORT_ETC2_EAC_RG11=0)
target_compile_definitions(tp_basisu PRIVATE ${GMB_DEFS})
set_target_properties(tp_basisu PROPERTIES CXX_STANDARD 17 CXX_VISIBILITY_PRESET hidden VISIBILITY_INLINES_HIDDEN ON)
set_target_properties(tp_zstddec PROPERTIES C_STANDARD 11 C_VISIBILITY_PRESET hidden)
foreach(lib tp_basisu tp_zstddec)
  set_target_properties(${lib} PROPERTIES POSITION_INDEPENDENT_CODE ON)
  if(MSVC)
    target_compile_options(${lib} PRIVATE /W0 /O2 "/FI${GMB_ROOT}/gmbasistextures_names.h")
    target_compile_definitions(${lib} PRIVATE NOMINMAX _CRT_SECURE_NO_WARNINGS)
  else()
    target_compile_options(${lib} PRIVATE -w -O3 -DNDEBUG -fno-strict-aliasing "-ffile-prefix-map=${CMAKE_SOURCE_DIR}=." -include "${GMB_ROOT}/gmbasistextures_names.h")
  endif()
endforeach()
if(MSVC)
  target_compile_options(tp_basisu PRIVATE /bigobj)
endif()

if(NOT EXT_MAIN_TARGET)
  set(EXT_MAIN_TARGET "${PROJECT_NAME}")
endif()
target_sources(${EXT_MAIN_TARGET} PRIVATE $<TARGET_OBJECTS:tp_basisu> $<TARGET_OBJECTS:tp_zstddec>)
target_compile_definitions(ext_third_party INTERFACE ${GMB_DEFS})
# SYSTEM: our strict build must not see warnings from the headers
target_include_directories(ext_third_party SYSTEM INTERFACE "${GMB_ROOT}/transcoder")
if(UNIX AND NOT APPLE AND NOT ANDROID)
  target_link_libraries(ext_third_party INTERFACE m pthread dl)
endif()
