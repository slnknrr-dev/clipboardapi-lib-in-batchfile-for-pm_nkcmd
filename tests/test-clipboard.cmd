@rem clipboard tests through nkcmd. Usage: tests\test-clipboard.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\clipboard-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\clipboard.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (js ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" clipboard --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "clipboard - clipboard text" "--help: first line"
@call "%N%" clipboard --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" clipboard >"%T%\saved.txt"
@set "HAD=%ERRORLEVEL%"
@call "%N%" clipboard set nkcmd test   one >"%T%\o.txt"
@call :rc 0 "set: 0 failures"
@call :first "OK SET" "set: line"
@call "%N%" clipboard >"%T%\o.txt"
@call :rc 1 "get: one line"
@call :first "nkcmd test one" "get: the words joined by spaces"
@(echo first line)>"%T%\in.txt"
@(echo second line)>>"%T%\in.txt"
@call "%N%" clipboard set <"%T%\in.txt" >NUL
@call "%N%" clipboard >"%T%\o.txt"
@call :rc 2 "set from standard input: two lines"
@call :first "first line" "set from standard input: text"
@call "%N%" clipboard clear >"%T%\o.txt"
@call :first "OK CLEAR" "clear"
@call "%N%" clipboard >"%T%\o.txt"
@call :rc 0 "after clear: no text"
@call "%N%" clipboard files >"%T%\o.txt"
@call :rc 0 "files: none after clear"
@type NUL >"%T%\dropped file.txt"
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -STA -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $c=New-Object Collections.Specialized.StringCollection; [void]$c.Add('%T%\dropped file.txt'); [Windows.Forms.Clipboard]::SetFileDropList($c)"
@call "%N%" clipboard files >"%T%\o.txt"
@call :rc 1 "files: one copied file"
@call :first "%T%\dropped file.txt" "files: its path"
@if not "%HAD%" == "0" @call "%N%" clipboard set <"%T%\saved.txt" >NUL

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
