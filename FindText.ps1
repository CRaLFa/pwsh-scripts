function Find-Text ($pattern, [switch] $i, [switch] $v, [switch] $n, [switch] $l, [switch] $r) {
	<#
	.SYNOPSIS
	grep のように、ファイルかパイプラインの入力から正規表現に一致する行を出す。

	.DESCRIPTION
	pattern の後に並べた引数を探すファイルとして扱い、ワイルドカードが使える。
	ファイルを渡さなければパイプラインの入力を探し、オブジェクトは画面に出る形の文字列にしてから探す。
	ファイルが 2 つ以上か -r のときは、行の前に「パス:」を付ける。
	パターンは .NET の正規表現で書く。

	.PARAMETER pattern
	探す正規表現。

	.PARAMETER i
	大文字と小文字を区別しない。

	.PARAMETER v
	一致しない行を出す。

	.PARAMETER n
	行の前に行番号を付ける。

	.PARAMETER l
	一致したファイルの名前だけを出す。

	.PARAMETER r
	フォルダの中を再帰的に探す。
	ファイルを渡さなければ今のフォルダを探す。

	.EXAMPLE
	Find-Text -n 'TODO' *.ps1

	.EXAMPLE
	Find-Text -r -i 'error' logs

	.EXAMPLE
	Get-Content a.txt | Find-Text -v '^\s*#'
	#>
	$params = @{ Pattern = $pattern; CaseSensitive = !$i; NotMatch = $v; List = $l }
	$paths = if ($r -and !$args) { '.' } else { $args }
	if ($paths) {
		# -r を付けずに渡したフォルダは、grep と同じく中を探さない。
		$files = if ($r) {
			Get-ChildItem -Path $paths -Recurse -File
		} else {
			Get-Item -Path $paths | Where-Object { !$_.PSIsContainer }
		}
		$prefix = $r -or @($files).Count -gt 1
		$found = $files | Select-String @params
	} else {
		$prefix = $false
		$found = $input | Out-String -Stream | Select-String @params
	}
	foreach ($m in $found) {
		$file = if ($m.Path -eq 'InputStream') { '(standard input)' } else { $m.RelativePath($PWD.Path) }
		if ($l) { $file; continue }
		$line = if ($n) { '{0}:{1}' -f $m.LineNumber, $m.Line } else { $m.Line }
		if ($prefix) { '{0}:{1}' -f $file, $line } else { $line }
	}
}
