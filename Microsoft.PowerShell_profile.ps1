function Get-IsAdministrator {
	$principal = [Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()
	$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# セッションの途中で権限は変わらないので、管理者かどうかは読み込む時に 1 回だけ調べる。
$PromptRole = if (Get-IsAdministrator) { 'Admin' } else { 'User' }

function prompt {
	'[{0}] {1} > ' -f $PromptRole, ((Get-Location).Path -split '::')[-1]
}

function Edit-Hosts {
	Start-Process `
		-FilePath wsl.exe `
		-ArgumentList 'vim /mnt/c/Windows/System32/drivers/etc/hosts' `
		-Verb RunAs
}

function Get-EnvironmentVariables {
	Get-ChildItem -Path env: | Sort-Object -Property Name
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

# wsl.exe や git が出す UTF-8 を化けずに読み、外部コマンドに渡す文字列も UTF-8 にする。
# [Text.Encoding]::UTF8 だと外部コマンドに渡す文字列の先頭に BOM が付くので、BOM 無しにする。
$OutputEncoding = [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false

Set-PSReadLineOption -EditMode Emacs -BellStyle None
Set-PSReadLineKeyHandler -Chord Ctrl+Insert -Function Copy
Set-PSReadLineKeyHandler -Chord Shift+Insert -Function Paste
Set-PSReadLineKeyHandler -Chord UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Chord DownArrow -Function HistorySearchForward
