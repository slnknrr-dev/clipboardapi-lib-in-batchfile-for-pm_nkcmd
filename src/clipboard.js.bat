@if (@X)==(@Y) @end /* clipboard: clipboard text. nkcmd package, JScript build, ABI 1..1
@rem nkcmd-features: get set clear
@if not defined NKCMD_VER (@echo clipboard - part of nkcmd. Install it with: nkcmd pm add clipboard>&2&@echo.>&2&@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" clipboard --help 1>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".clipboard.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.clipboard.bad%" == "0" (@set ".clipboard.bad="&@echo clipboard: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".clipboard.bad="
@if exist "%~dpn0.js" (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~dpn0.js" %*) else (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*)
@goto :eof
*/
// Reading: htmlfile clipboardData (works from cscript). Writing: clip.exe with a UTF-16 file,
// because clipboardData.setData returns true but does nothing in current IE modes.
var A = WScript.Arguments, a = [], sh = new ActiveXObject("WScript.Shell"), fso = new ActiveXObject("Scripting.FileSystemObject");
var WIN = sh.ExpandEnvironmentStrings("%WinDir%");
for (var i = 1; i < A.length; i++) a.push(A(i));
function say(s) { try { WScript.StdOut.WriteLine(s); } catch (e) { s = String(s); for (var j = 0; j < s.length; j++) { try { WScript.StdOut.Write(s.charAt(j)); } catch (x) { WScript.StdOut.Write("?"); } } WScript.StdOut.WriteLine(""); } }
function fail(s) { WScript.StdErr.WriteLine("clipboard: " + s); WScript.Quit(-1); }
function help() {
  say("clipboard - clipboard text");
  say("  clipboard                 the text in the clipboard; errorlevel = lines (0 when there is no text)");
  say("  clipboard set <text...>   puts the words, joined by spaces; OK|FAIL SET; errorlevel = failures");
  say("  clipboard set             puts standard input: echo text| nkcmd clipboard set");
  say("  clipboard clear           OK|FAIL CLEAR");
  say("  clipboard files           paths of files copied in Explorer: in the PowerShell build (nkcmd passes it on)");
}
function put(text) {
  var tmp = fso.BuildPath(sh.ExpandEnvironmentStrings("%TEMP%"), fso.GetTempName());
  var f = fso.CreateTextFile(tmp, true, true); f.Write(text); f.Close();
  var rc = sh.Run('"' + WIN + '\\System32\\cmd.exe" /d /c ""' + WIN + '\\System32\\clip.exe" < "' + tmp + '""', 0, true);
  try { fso.DeleteFile(tmp); } catch (e) {}
  return rc;
}
var rest = [];
for (var i = 0; i < a.length; i++) {
  if (a[i] == "--help" || a[i] == "-h" || a[i] == "/?" || a[i] == "-?") { help(); WScript.Quit(0); }
  if (!rest.length && a[i].substr(0, 2) == "--") fail("unknown option " + a[i]);
  rest.push(a[i]);
}
var verb = rest.length ? rest.shift().toLowerCase() : "";
if (verb == "") {
  var t = null;
  try { t = new ActiveXObject("htmlfile").parentWindow.clipboardData.getData("Text"); } catch (e) {}
  // htmlfile reads nothing both from an empty clipboard and when Internet Explorer may not read it
  // (Enhanced Security Configuration on Windows Server): -9 lets the PowerShell build answer instead.
  if (t == null || String(t).replace(/\uFEFF/g, "") === "") WScript.Quit(-9);
  var lines = String(t).replace(/\uFEFF/g, "").replace(/\r\n$/, "").split(/\r\n|\n|\r/);
  for (var i = 0; i < lines.length; i++) say(lines[i]);
  WScript.Quit(lines.length);
}
if (verb == "set") {
  var text = rest.length ? rest.join(" ") : WScript.StdIn.ReadAll().replace(/\r?\n$/, "");
  if (put(text) == 0) { say("OK SET"); WScript.Quit(0); }
  say("FAIL SET"); WScript.Quit(1);
}
if (verb == "clear") {
  if (put("") == 0) { say("OK CLEAR"); WScript.Quit(0); }
  say("FAIL CLEAR"); WScript.Quit(1);
}
// not in this build: -9 makes nkcmd pass the call to the next build (PowerShell)
if (verb == "files") WScript.Quit(-9);
fail("unknown command " + verb);
