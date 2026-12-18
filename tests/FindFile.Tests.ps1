<#
.SYNOPSIS
一時フォルダにファイルを作り、Find-File が期待したパスを出すかを確かめる。

.DESCRIPTION
失敗したケースがあれば終了コード 1 で終わる。
#>

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot ..\FindFile.ps1)

$dir = Join-Path ([IO.Path]::GetTempPath()) ('FindFile.Tests-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path (Join-Path $dir sub\deep) | Out-Null
foreach ($f in 'a.txt', 'b.log', 'sub\c.txt', 'sub\deep\d.txt') {
	New-Item -ItemType File -Path (Join-Path $dir $f) | Out-Null
}

# Run の出力から一時フォルダの部分を外し、並べ替えたものが Expected と同じかを見る。
$cases = @(
	@{ Label = 'ワイルドカード'; Run = { Find-File $dir *.txt }; Expected = 'a.txt', 'sub\c.txt', 'sub\deep\d.txt' }
	@{ Label = '名前を省く'; Run = { Find-File (Join-Path $dir sub) }; Expected = 'sub\c.txt', 'sub\deep', 'sub\deep\d.txt' }
	@{ Label = 'maxdepth 1'; Run = { Find-File $dir *.txt 1 }; Expected = 'a.txt', 'sub\c.txt' }
	@{ Label = 'maxdepth 0'; Run = { Find-File $dir *.txt 0 }; Expected = 'a.txt', 'sub\c.txt', 'sub\deep\d.txt' }
	@{ Label = '一致なし'; Run = { Find-File $dir *.csv }; Expected = @() }
)

$failed = 0
try {
	foreach ($case in $cases) {
		$actual = @(& $case.Run | ForEach-Object { $_.Substring($dir.Length + 1) } | Sort-Object)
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
	Remove-Item -Path $dir -Recurse -Force
}

Write-Host "$($cases.Count - $failed) / $($cases.Count) 件成功"
exit [int]($failed -gt 0)
