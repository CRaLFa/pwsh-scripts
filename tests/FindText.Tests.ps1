<#
.SYNOPSIS
一時フォルダにファイルを作り、Find-Text が grep と同じ形で行を出すかを確かめる。

.DESCRIPTION
失敗したケースがあれば終了コード 1 で終わる。
#>

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot ..\FindText.ps1)

$dir = Join-Path ([IO.Path]::GetTempPath()) ('FindText.Tests-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path (Join-Path $dir sub) | Out-Null
Set-Content -Path (Join-Path $dir a.txt) -Value 'foo', 'Foo', 'bar'
Set-Content -Path (Join-Path $dir b.txt) -Value 'bar', 'foo1'
Set-Content -Path (Join-Path $dir sub\c.txt) -Value 'x foo'

# Run は一時フォルダを今のフォルダにして呼ぶ。
$cases = @(
	@{ Label = 'ファイル 1 つ'; Run = { Find-Text foo a.txt }; Expected = , 'foo' }
	@{ Label = '-i'; Run = { Find-Text -i foo a.txt }; Expected = 'foo', 'Foo' }
	@{ Label = '-v'; Run = { Find-Text -v foo a.txt }; Expected = 'Foo', 'bar' }
	@{ Label = '-n'; Run = { Find-Text -n bar a.txt }; Expected = , '3:bar' }
	@{ Label = 'ファイル 2 つ'; Run = { Find-Text foo a.txt b.txt }; Expected = 'a.txt:foo', 'b.txt:foo1' }
	@{ Label = 'ワイルドカード'; Run = { Find-Text bar *.txt }; Expected = 'a.txt:bar', 'b.txt:bar' }
	@{ Label = '-l'; Run = { Find-Text -l foo *.txt }; Expected = 'a.txt', 'b.txt' }
	@{ Label = '-r でフォルダを省く'; Run = { Find-Text -r 'x f' }; Expected = , 'sub\c.txt:x foo' }
	@{ Label = '-r -n でフォルダを渡す'; Run = { Find-Text -r -n foo sub }; Expected = , 'sub\c.txt:1:x foo' }
	@{ Label = '正規表現'; Run = { Find-Text 'o\d$' b.txt }; Expected = , 'foo1' }
	@{ Label = 'パイプライン'; Run = { 'abc', 'xyz' | Find-Text y }; Expected = , 'xyz' }
	@{ Label = 'パイプラインで -n'; Run = { 'abc', 'xyz' | Find-Text -n y }; Expected = , '2:xyz' }
	@{ Label = 'パイプラインで -l'; Run = { 'abc' | Find-Text -l a }; Expected = , '(standard input)' }
	@{ Label = '-r なしでフォルダを渡す'; Run = { Find-Text foo sub }; Expected = @() }
)

$failed = 0
Push-Location $dir
try {
	foreach ($case in $cases) {
		$actual = @(& $case.Run)
		if (($actual -join ', ') -ceq ($case.Expected -join ', ')) {
			Write-Host "PASS  $($case.Label)"
		} else {
			$failed++
			Write-Host "FAIL  $($case.Label)" -ForegroundColor Red
			Write-Host "  期待: $($case.Expected -join ', ')"
			Write-Host "  実際: $($actual -join ', ')"
		}
	}
} finally {
	Pop-Location
	Remove-Item -Path $dir -Recurse -Force
}

Write-Host "$($cases.Count - $failed) / $($cases.Count) 件成功"
exit [int]($failed -gt 0)
