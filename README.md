# clipboard: clipboard text for nkcmd

| field | value |
|---|---|
| kind | package |
| name | clipboard |
| version | 0.1.0 |
| category | desktop |
| builds | js ps |
| abi | 1 |

Reads the text in the clipboard line by line and puts text into it, from arguments or from standard input. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: JScript, PowerShell. nkcmd runs the faster build first and passes a command it lacks to the other one; `--help` comes from the build with more features (`nkcmd pm ls` shows them). `NKCMD_HOST=js` or `NKCMD_HOST=ps` puts that build first.

## Install

```bat
nkcmd pm add clipboard
```

From a local file instead of the index: `nkcmd pm add clipboard.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd clipboard                 the text in the clipboard; errorlevel = lines (0 when there is no text)
nkcmd clipboard set <text...>   puts the words, joined by spaces; OK|FAIL SET; errorlevel = failures
nkcmd clipboard set             puts standard input: echo text| nkcmd clipboard set
nkcmd clipboard clear           OK|FAIL CLEAR
nkcmd clipboard files           paths of files copied in Explorer; errorlevel = count
```

```bat
for /f "delims=" %%l in ('nkcmd clipboard') do echo got: %%l
dir /b | nkcmd clipboard set
```

Text is written through `clip.exe` (Windows Vista and newer) as UTF-16, so any language survives the round trip. The JScript build reads through Internet Explorer's `clipboardData`, which reads nothing on Windows Server with Enhanced Security Configuration; whenever it reads nothing, the PowerShell build gives the answer, so an empty clipboard takes the slower path. Printing follows the console code page: characters outside it come out as `?`. The tests change the clipboard and put the old text back when they finish.

From another batch file, call it with `call nkcmd clipboard ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\clipboard.nkpkg from every src\clipboard.<host>.bat; version from the table above
tests\test-clipboard.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `clipboard.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
