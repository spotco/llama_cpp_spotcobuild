@echo off
setlocal EnableExtensions

rem Build the SpotcoBuild Release runtime with MSVC, Ninja, and CUDA.
cd /d "%~dp0"

set "VSDEV=C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\Common7\Tools\VsDevCmd.bat"
set "CMAKE=C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
set "NINJA=C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"
if not defined CUDA_PATH set "CUDA_PATH=%ProgramFiles%\NVIDIA GPU Computing Toolkit\CUDA\v13.4"
set "BUILD_DIR=%~dp0build-qwen4-cuda13"

if exist "%VSDEV%" goto vsdev_exists
echo ERROR: Visual Studio developer command file not found:
echo        %VSDEV%
exit /b 1

:vsdev_exists
if exist "%CMAKE%" goto cmake_exists
echo ERROR: CMake not found:
echo        %CMAKE%
exit /b 1

:cmake_exists
if exist "%NINJA%" goto ninja_exists
echo ERROR: Ninja not found:
echo        %NINJA%
exit /b 1

:ninja_exists
if exist "%CUDA_PATH%\bin\nvcc.exe" goto cuda_exists
echo ERROR: CUDA compiler not found:
echo        %CUDA_PATH%\bin\nvcc.exe
exit /b 1

:cuda_exists

call "%VSDEV%" -arch=x64
if not errorlevel 1 goto dev_environment_ready
echo ERROR: failed to initialize the Visual Studio x64 build environment.
exit /b 1

:dev_environment_ready
set "PATH=%CUDA_PATH%\bin;%PATH%"

echo.
echo === Configuring llama.cpp ===
"%CMAKE%" -S "%~dp0." -B "%BUILD_DIR%" -G Ninja ^
  -DCMAKE_MAKE_PROGRAM="%NINJA%" ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DGGML_NATIVE=ON ^
  -DGGML_CUDA=ON ^
  -DCMAKE_CUDA_COMPILER="%CUDA_PATH%\bin\nvcc.exe" ^
  -DCMAKE_CUDA_ARCHITECTURES=89 ^
  -DCMAKE_CUDA_FLAGS="-allow-unsupported-compiler" ^
  -DLLAMA_BUILD_SERVER=ON ^
  -DLLAMA_BUILD_TESTS=ON
if not errorlevel 1 goto configure_succeeded
echo ERROR: CMake configuration failed.
exit /b 1

:configure_succeeded
echo.
echo === Building llama-server ===
"%CMAKE%" --build "%BUILD_DIR%" --target llama-server llama-cli llama-bench --parallel 8
if not errorlevel 1 goto build_succeeded
echo ERROR: llama-server build failed.
exit /b 1

:build_succeeded
echo.
echo Build complete:
echo   %BUILD_DIR%\bin\llama-server.exe
exit /b 0
