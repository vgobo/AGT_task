@echo off

rem 1 = mex script filepath
rem 2 = mex include path
rem 3 = script path (containing this file)
rem 4 = setup script filepath
rem 5 = input filepath
rem 6 = option
rem 7 = output filepath

call %4

if not exist %5 (
    echo can't find %5
    exit 1
)

if "%6"=="compile" (
    call %1 -output %7 %5
) else if "%6"=="preprocess" (
    %SETUP_COMPILER%
    cl -E -I %2 %5 > %7
)

if exist %7 (
    echo CPU compilation successful
    exit 0
) else (
    echo CPU compilation failed
    exit 1
)
