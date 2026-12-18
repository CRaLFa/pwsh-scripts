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

function Find-File ($path, $name, [int] $maxdepth, [switch] $gui) {
	$params = @{ Path = $path; Filter = $name }
	if ($maxdepth -gt 0) {
		$params.Depth = $maxdepth
	} else {
		$params.Recurse = $true
	}
	if ($gui) {
		Get-ChildItem @params | Select-Object -Property FullName | Out-GridView
	} else {
		Get-ChildItem @params | ForEach-Object { $_.FullName }
	}
}

Set-Alias hosts Edit-Hosts
Set-Alias env Edit-EnvironmentVariables
Set-Alias find Find-File

. (Join-Path $PSScriptRoot SendKey.ps1)

Set-PSReadLineKeyHandler -Chord Alt+b -Function BackwardWord
Set-PSReadLineKeyHandler -Chord Alt+d -Function KillWord
Set-PSReadLineKeyHandler -Chord Alt+f -Function ForwardWord
Set-PSReadLineKeyHandler -Chord Ctrl+a -Function BeginningOfLine
Set-PSReadLineKeyHandler -Chord Ctrl+d -Function DeleteCharOrExit
Set-PSReadLineKeyHandler -Chord Ctrl+e -Function EndOfLine
Set-PSReadLineKeyHandler -Chord Ctrl+k -Function KillLine
Set-PSReadLineKeyHandler -Chord Ctrl+u -Function BackwardKillLine
Set-PSReadLineKeyHandler -Chord Ctrl+w -Function BackwardKillWord
Set-PSReadLineKeyHandler -Chord Ctrl+Insert -Function Copy
Set-PSReadLineKeyHandler -Chord Tab -Function Complete
