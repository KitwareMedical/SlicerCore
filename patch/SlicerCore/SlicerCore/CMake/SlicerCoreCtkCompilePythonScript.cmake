# Mock of ctkMacroCompilePythonScript, this will install the scripts in the wheel
function(ctkMacroCompilePythonScript)
  cmake_parse_arguments(PARSE_ARGV 0 arg
      "NO_INSTALL_SUBDIR;GLOBAL_TARGET"
      "TARGET_NAME;SCRIPTS;RESOURCES;SOURCE_DIR;DESTINATION_DIR;INSTALL_DIR"
      ""
  )

  if(NOT arg_SOURCE_DIR)
    set(arg_SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR})
  endif()

  foreach(script IN LISTS arg_SCRIPTS)
    cmake_path(ABSOLUTE_PATH script BASE_DIRECTORY "${arg_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE script_abs)
    install(FILES "${script_abs}" DESTINATION "${arg_INSTALL_DIR}")
  endforeach()
endfunction()