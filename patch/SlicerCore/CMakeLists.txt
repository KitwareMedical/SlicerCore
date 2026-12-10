cmake_minimum_required(VERSION 3.21...3.31)

project(${SKBUILD_PROJECT_NAME} VERSION ${SKBUILD_PROJECT_VERSION})

option(BUILD_SHARED_LIBS "Build shared libraries." ON)
option(BUILD_SDK "If ON, build SlicerCore-SDK instead of SlicerCore runtime" OFF)
option(USE_SUPERBUILD "Build dependencies using Slicer superbuild" ON)

list(APPEND CMAKE_MODULE_PATH
  "${CMAKE_CURRENT_SOURCE_DIR}/SlicerCore/CMake"
  "${CMAKE_CURRENT_SOURCE_DIR}/../CMake"
)

include(SlicerVTKModuleHeaderWrapper)
include(SlicerCheckITKModuleEnabled)
include(SlicerCoreCtkCompilePythonScript)

if(USE_SUPERBUILD)
  include(SlicerCoreSuperbuild)
  return()
endif()

# Define some variables that are expected to be present when building the modules.
set(Slicer_USE_PYTHONQT TRUE)
set(Slicer_MAIN_PROJECT_APPLICATION_NAME "SlicerCore")
set(Slicer_MAIN_PROJECT_VERSION_MAJOR "${PROJECT_VERSION_MAJOR}")
set(Slicer_MAIN_PROJECT_VERSION_MINOR "${PROJECT_VERSION_MINOR}")
set(Slicer_MAIN_PROJECT_VERSION_PATCH "${PROJECT_VERSION_PATCH}")
set(Slicer_MAIN_PROJECT_REVISION "${PROJECT_VERSION_TWEAK}")
# Our site-packages dir is ., because we are building a wheel, that will be installed in a site-packages!
set(Slicer_INSTALL_SITE_PACKAGES_DIR .)
set(Slicer_INSTALL_QTLOADABLEMODULES_SITE_PACKAGES_DIR .)
# We have to provide share dirs as the modules code always uses them.
set(Slicer_INSTALL_SHARE_DIR slicer_core/share)
set(Slicer_INSTALL_QTLOADABLEMODULES_SHARE_DIR slicer_core/share)

# Make this file available as it may be included.
# Note that we don't need to install it, it is only included in a few source files, not headers.
configure_file(
  ${CMAKE_CURRENT_SOURCE_DIR}/../CMake/vtkSlicerVersionConfigureMinimal.h.in
  ${CMAKE_CURRENT_BINARY_DIR}/vtkSlicerVersionConfigureMinimal.h
)
include_directories(${CMAKE_CURRENT_BINARY_DIR})

if(BUILD_SDK AND (NOT DEFINED SDK_DEPS_DIR OR NOT EXISTS "${SDK_DEPS_DIR}"))
  message(FATAL_ERROR "SDK_DEPS_DIR must be defined to the location of ITK (and its dependencies) and vtkAddon install trees.")
endif()

set(modules
  # Libs/
  Slicer::ITK
  Slicer::RemoteIO
  Slicer::SegmentationCore
  Slicer::Teem
  # Libs/MRML
  Slicer::MRMLCLI
  Slicer::MRMLCore
  Slicer::MRMLDisplayableManager
  Slicer::MRMLLogic
  # Modules/Loadable
  Slicer::AnnotationsModuleLogic
  Slicer::AnnotationsModuleMRML
  Slicer::BaseLogic
  Slicer::CamerasModuleLogic
  Slicer::ColorsModuleLogic
  Slicer::ColorsModuleMRML
  Slicer::ColorsModuleMRMLDisplayableManager
  Slicer::ColorsModuleVTKWidgets
  Slicer::CropVolumeModuleLogic
  Slicer::CropVolumeModuleMRML
  Slicer::DataModuleLogic
  Slicer::LayerDMModuleLogic
  Slicer::LayerDMModuleMRML
  Slicer::LayerDMModuleMRMLDisplayableManager
  Slicer::MarkupsModuleLogic
  Slicer::MarkupsModuleMRML
  Slicer::MarkupsModuleMRMLDisplayableManager
  Slicer::MarkupsModuleVTKWidgets
  Slicer::ModelsModuleLogic
  Slicer::PlotsModuleLogic
  Slicer::ReformatModuleLogic
  Slicer::SceneViewsModuleLogic
  Slicer::SegmentationsModuleLogic
  Slicer::SegmentationsModuleMRML
  Slicer::SegmentationsModuleMRMLDisplayableManager
  Slicer::SequencesModuleLogic
  Slicer::SequencesModuleMRML
  Slicer::SubjectHierarchyModuleLogic
  Slicer::TablesModuleLogic
  Slicer::TerminologiesModuleLogic
  Slicer::TextsModuleLogic
  Slicer::TransformsModuleLogic
  Slicer::TransformsModuleMRMLDisplayableManager
  Slicer::UnitsModuleLogic
  Slicer::ViewControllersModuleLogic
  Slicer::VolumeRenderingModuleLogic
  Slicer::VolumeRenderingModuleMRML
  Slicer::VolumeRenderingModuleMRMLDisplayableManager
  Slicer::VolumesModuleLogic
)

set(layout Runtime)
if(BUILD_SDK)
  set(layout SDK)
endif()

include(VTKSDKPythonWheelHelper)

vtksdk_build_modules(${SKBUILD_PROJECT_NAME}
  SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/.."
  MODULES ${modules}
  LAYOUT ${layout}
)

if(BUILD_SDK)
  vtksdk_install_modules_sdk(${SKBUILD_PROJECT_NAME}
    MODULES ${modules}
    PREFIX_PATHS
      "slicer_core_sdk/content/third_party"
    CMAKE_MODULES_INCLUDED
      "${CMAKE_CURRENT_SOURCE_DIR}/../CMake/SlicerVTKModuleHeaderWrapper.cmake"
  )

  # Install dependencies required to consume SlicerCore as a SDK
  install(
    DIRECTORY "${SDK_DEPS_DIR}/"
    DESTINATION slicer_core_sdk/content/third_party
    USE_SOURCE_PERMISSIONS
  )
else()
  vtksdk_generate_package_init(${SKBUILD_PROJECT_NAME}
    MODULES ${modules}
    CONTENT "@PACKAGE_INIT@\nfrom .vtkAddonPython import *\n@PACKAGE_UNINIT@"
  )

  vtksdk_install_runtimes_deps(${SKBUILD_PROJECT_NAME}
    MODULES ${modules}
    PATHS # Add search paths for Windows, the $<CONFIG> versions are there for MSBuild support
      "${SDK_DEPS_DIR}/bin"
      "${SlicerExecutionModel_DIR}/ModuleDescriptionParser/bin"
      "${SlicerExecutionModel_DIR}/ModuleDescriptionParser/bin/$<CONFIG>"
      "${Teem_DIR}/bin"
      "${Teem_DIR}/bin/$<CONFIG>"
      "${LibArchive_DIR}/bin"
      "${LibArchive_DIR}/bin/$<CONFIG>"
      "${JsonCpp_DIR}/bin"
      "${JsonCpp_DIR}/bin/$<CONFIG>"
  )

  install(DIRECTORY ${vtkAddon_PYTHON_DIR}/ DESTINATION slicer_core)
  install(FILES
    "${CMAKE_SOURCE_DIR}/SlicerCore/Python/slicer_core/share/__init__.py"
    DESTINATION slicer_core/share
  )

  # These scripts enable users to use slicer in python as-if they were using SlicerPython
  # Example: `import slicer; slicer.vtkMRMLNode()`
  install(FILES
    "${CMAKE_SOURCE_DIR}/SlicerCore/Python/slicer/__init__.py"
    "${CMAKE_SOURCE_DIR}/SlicerCore/Python/slicer/slicer_core.py"
    DESTINATION slicer
  )

  # Install scripts from classic SlicerPython
  # Everything related to ctk, qt, etc is not supported,
  # so calling some function of util.py will fail at runtime.
  set(Slicer_PYTHON_SOURCE_DIR "${CMAKE_SOURCE_DIR}/../Base/Python")
  install(FILES
    "${Slicer_PYTHON_SOURCE_DIR}/slicer/util.py"
    DESTINATION slicer
  )
endif()
