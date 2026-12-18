function prompt {
	$role = if (Get-IsAdministrator) { 'Admin' } else { 'User' }
	'[{0}] {1} > ' -f $role, ((Get-Location).Path -split '::')[-1]
}

function Get-IsAdministrator {
	$principal = [Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()
	$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Edit-Hosts {
	Start-Process `
		-FilePath wsl.exe `
		-ArgumentList 'vim /mnt/c/Windows/System32/drivers/etc/hosts' `
		-Verb RunAs
}

function Get-EnvironmentVariables {
	[Environment]::GetEnvironmentVariables().GetEnumerator() | Sort-Object -Property Key
}

function Edit-EnvironmentVariables {
	Start-Process `
		-FilePath rundll32.exe `
		-ArgumentList 'sysdm.cpl,EditEnvironmentVariables' `
		-Verb RunAs
}

. (Join-Path $PSScriptRoot FindFile.ps1)
. (Join-Path $PSScriptRoot FindText.ps1)
. (Join-Path $PSScriptRoot SendKey.ps1)

Set-Alias hosts Edit-Hosts
Set-Alias env Edit-EnvironmentVariables
Set-Alias find Find-File
Set-Alias grep Find-Text

Set-PSReadLineOption -EditMode Emacs
Set-PSReadLineKeyHandler -Chord Ctrl+Insert -Function Copy
Set-PSReadLineKeyHandler -Chord Shift+Insert -Function Paste
