# pwsh-scripts

PowerShell profile and utility scripts for Windows

## Files

| File | Description |
| --- | --- |
| `Microsoft.PowerShell_profile.ps1` | Profile: prompt showing Admin/User, helper functions (`Edit-Hosts`, `Edit-EnvironmentVariables`, `Find-File`, etc.), Emacs-like PSReadLine key bindings. Loads `SendKey.ps1`. |
| `SendKey.ps1` | Defines `Send-Key`, which presses keys in order via `SendInput` (e.g. `Send-Key Ctrl+A,Ctrl+C`). Runs `Send-Key` with its arguments when executed directly. |
| `SendKey.Tests.ps1` | Checks that `SendKey.ps1` delivers keys in the expected order, using a low-level keyboard hook. |
