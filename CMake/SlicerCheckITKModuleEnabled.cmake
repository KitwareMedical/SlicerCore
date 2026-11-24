#[==[.rst:
.. cmake:command:: slicer_available_itk_components

  Filters given `COMPONENTS` with available ITK components. Output filtered list in `${VAR}`.

  - `VAR`: Output variable
  - `COMPONENTS`: List of ITK components names to filter.

  .. code-block:: cmake

  slicer_available_itk_components(VAR <output_var> COMPONENTS <components...>)
#]==]
function(slicer_check_itk_module_enabled)
    cmake_parse_arguments(PARSE_ARGV 0 arg
    ""
    "VAR"
    "COMPONENTS"
  )
  if(NOT arg_VAR)
    message(FATAL_ERROR "Argument VAR must be specified.")
  endif()

  find_package(ITK QUIET CONFIG)
  set(available)
  foreach(component IN LISTS arg_COMPONENTS)
    if(component IN_LIST ITK_MODULES_ENABLED)
      list(APPEND available "${component}")
    endif()
  endforeach()

  set(${arg_VAR} ${available} PARENT_SCOPE)
endfunction()
