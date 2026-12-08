@rem clipboard: clipboard text. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: get set clear files
@if not defined NKCMD_VER (@echo clipboard - part of nkcmd. Install it with: nkcmd pm add clipboard, then: nkcmd clipboard --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".clipboard.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.clipboard.bad%" == "0" (@set ".clipboard.bad="&@echo clipboard: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".clipboard.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -STA -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'clipboard'
# PowerShell 2.0 compatible. Exit codes with "exit N" (also from functions); [Environment]::Exit costs seconds.
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Warn([string]$s) { [Console]::Error.WriteLine("${PKG}: $s") }
function Fail([string]$s) { Warn $s; exit -1 }
function IsHelp([string]$x) { $x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?' }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$CMD = ''; if ($argv.Count) { $CMD = $argv[0] }
$a = @($argv | Select-Object -Skip 1)
# native code is compiled once into %LOCALAPPDATA%\nkcmd.cli\native, named by a hash of its source
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
Add-Type -AssemblyName System.Windows.Forms
function Help {
  Say 'clipboard - clipboard text'
  Say '  clipboard                 the text in the clipboard; errorlevel = lines (0 when there is no text)'
  Say '  clipboard set <text...>   puts the words, joined by spaces; OK|FAIL SET; errorlevel = failures'
  Say '  clipboard set             puts standard input: echo text| nkcmd clipboard set'
  Say '  clipboard clear           OK|FAIL CLEAR'
  Say '  clipboard files           paths of files copied in Explorer; errorlevel = count'
}
$rest = @()
foreach ($x in $a) {
  if (IsHelp $x) { Help; exit 0 }
  if (-not $rest.Count -and $x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
$verb = ''; if ($rest.Count) { $verb = $rest[0].ToLower() }
switch ($verb) {
  '' {
    $t = [Windows.Forms.Clipboard]::GetText().Replace([string][char]0xFEFF, '')
    if ($t -eq '') { exit 0 }
    $lines = [regex]::Split(($t -replace "`r`n$", ''), "`r`n|`n|`r")
    foreach ($l in $lines) { Say $l }
    exit $lines.Count
  }
  'set' {
    if ($rest.Count -gt 1) { $text = (@($rest | Select-Object -Skip 1)) -join ' ' } else { $text = [Console]::In.ReadToEnd() -replace "`r?`n$", '' }
    try { if ($text -eq '') { [Windows.Forms.Clipboard]::Clear() } else { [Windows.Forms.Clipboard]::SetText($text) }; Say 'OK SET'; exit 0 } catch { Say 'FAIL SET'; exit 1 }
  }
  'clear' { try { [Windows.Forms.Clipboard]::Clear(); Say 'OK CLEAR'; exit 0 } catch { Say 'FAIL CLEAR'; exit 1 } }
  'files' {
    $n = 0
    if ([Windows.Forms.Clipboard]::ContainsFileDropList()) { foreach ($p in [Windows.Forms.Clipboard]::GetFileDropList()) { Say $p; $n++ } }
    exit $n
  }
  default { Fail "unknown command $verb" }
}
