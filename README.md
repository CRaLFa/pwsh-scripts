# pwsh-scripts

PowerShell profile and utility scripts for Windows

## Files

| File | Description |
| --- | --- |
| `Microsoft.PowerShell_profile.ps1` | Profile: prompt showing Admin/User, helper functions (`Edit-Hosts`, `Edit-EnvironmentVariables`, etc.), aliases `find` and `grep`, PSReadLine in Emacs mode. Loads the scripts below. |
| `FindFile.ps1` | Defines `Find-File` (alias `find`), which lists the full paths of files matching a name under a folder. |
| `FindText.ps1` | Defines `Find-Text` (alias `grep`), a grep-like wrapper around `Select-String` with `-i`, `-v`, `-n`, `-l` and `-r`. |
| `SendKey.ps1` | Defines `Send-Key`, which presses keys in order via `SendInput` (e.g. `Send-Key Ctrl+A,Ctrl+C`). Runs `Send-Key` with its arguments when executed directly. |
| `tests/FindFile.Tests.ps1` | Tests for `Find-File`. |
| `tests/FindText.Tests.ps1` | Tests for `Find-Text`. |
| `tests/SendKey.Tests.ps1` | Checks that `SendKey.ps1` delivers keys in the expected order, using a low-level keyboard hook. |

## Tests

Each test is a plain script that prints PASS / FAIL per case and exits with code 1 if any case fails.

```powershell
powershell -NoProfile -File tests\FindText.Tests.ps1
```

To run all tests:

```powershell
Get-ChildItem tests\*.Tests.ps1 | ForEach-Object { powershell -NoProfile -File $_.FullName }
```

`SendKey.Tests.ps1` swallows the keys it sends, so they do not reach the focused window.
