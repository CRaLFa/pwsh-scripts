function Find-File ($path, $name, [int] $maxdepth, [switch] $gui) {
	<#
	.SYNOPSIS
	フォルダの中から名前に一致するファイルとフォルダを探し、フルパスを出す。

	.PARAMETER path
	探すフォルダ。

	.PARAMETER name
	探す名前で、*.txt のようにワイルドカードが使える。

	.PARAMETER maxdepth
	何階層下まで探すか。
	1 なら path の直下とその 1 つ下まで探す。
	省くか 0 以下なら全ての階層を探す。

	.PARAMETER gui
	結果を Out-GridView で表示する。

	.EXAMPLE
	Find-File . *.ps1

	.EXAMPLE
	Find-File C:\Users *.log 2
	#>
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
