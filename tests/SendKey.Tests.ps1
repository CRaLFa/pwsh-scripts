<#
.SYNOPSIS
SendKey.ps1 が送るキーを低レベルキーボードフックで受けて、期待した順に届くかを確かめる。

.DESCRIPTION
受けたキーのうち注入されたものは送り先へ渡さずに握りつぶすので、テスト中にフォーカスのあるウィンドウへは入力されない。
手で打ったキーはそのまま通す。
失敗したケースがあれば終了コード 1 で終わる。
#>

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;

public static class KeyHook
{
	delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);

	[DllImport("user32.dll", SetLastError = true)]
	static extern IntPtr SetWindowsHookEx(int idHook, HookProc lpfn, IntPtr hMod, uint dwThreadId);
	[DllImport("user32.dll")]
	static extern bool UnhookWindowsHookEx(IntPtr hhk);
	[DllImport("user32.dll")]
	static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);
	[DllImport("user32.dll")]
	static extern int GetMessage(out MSG lpMsg, IntPtr hWnd, uint wMsgFilterMin, uint wMsgFilterMax);
	[DllImport("user32.dll")]
	static extern bool PostThreadMessage(uint idThread, uint Msg, IntPtr wParam, IntPtr lParam);
	[DllImport("kernel32.dll")]
	static extern IntPtr GetModuleHandle(string lpModuleName);
	[DllImport("kernel32.dll")]
	static extern uint GetCurrentThreadId();

	struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam, lParam; public uint time; public int x, y; }

	const int WH_KEYBOARD_LL = 13;
	const uint WM_QUIT = 0x0012;
	const int LLKHF_EXTENDED = 0x01;
	const int LLKHF_INJECTED = 0x10;
	const int LLKHF_UP = 0x80;

	public static readonly List<string> Log = new List<string>();
	static HookProc proc;
	static uint threadId;
	static Thread thread;

	// フックを仕掛けたスレッドでメッセージを回さないとコールバックが呼ばれないので、専用のスレッドで回す。
	public static void Start()
	{
		var ready = new ManualResetEvent(false);
		Exception error = null;
		thread = new Thread(() =>
		{
			threadId = GetCurrentThreadId();
			IntPtr hook = IntPtr.Zero;
			proc = (nCode, wParam, lParam) =>
			{
				int flags = Marshal.ReadInt32(lParam, 8);
				if (nCode < 0 || (flags & LLKHF_INJECTED) == 0)
					return CallNextHookEx(hook, nCode, wParam, lParam);
				int vk = Marshal.ReadInt32(lParam);
				lock (Log)
					Log.Add(string.Format("{0} {1:X2}{2}", (flags & LLKHF_UP) != 0 ? "up" : "dn", vk, (flags & LLKHF_EXTENDED) != 0 ? " ext" : ""));
				return (IntPtr) 1;
			};
			hook = SetWindowsHookEx(WH_KEYBOARD_LL, proc, GetModuleHandle(null), 0);
			if (hook == IntPtr.Zero)
				error = new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
			ready.Set();
			if (hook == IntPtr.Zero)
				return;
			MSG msg;
			while (GetMessage(out msg, IntPtr.Zero, 0, 0) > 0) { }
			UnhookWindowsHookEx(hook);
		});
		thread.IsBackground = true;
		thread.Start();
		ready.WaitOne();
		if (error != null)
			throw error;
	}

	public static void Stop()
	{
		PostThreadMessage(threadId, WM_QUIT, IntPtr.Zero, IntPtr.Zero);
		thread.Join();
	}

	public static string[] Take()
	{
		lock (Log)
		{
			var result = Log.ToArray();
			Log.Clear();
			return result;
		}
	}
}
'@

$sendKey = Join-Path $PSScriptRoot ..\SendKey.ps1

# Keys は Send-Key に渡す引数、Expected は届くキーの並びで、$null ならエラーで止まってキーが届かないことを期待する。
# Run を持つケースは Send-Key の代わりにそれを呼ぶ。
$cases = @(
	@{ Keys = '0', '9', 'a', 'Z'; Expected = 'dn 30', 'up 30', 'dn 39', 'up 39', 'dn 41', 'up 41', 'dn 5A', 'up 5A' }
	@{ Keys = , 'Enter'; Expected = 'dn 0D', 'up 0D' }
	@{ Keys = , 'Ctrl+A'; Expected = 'dn A2', 'dn 41', 'up 41', 'up A2' }
	@{ Keys = , 'Ctrl+Shift+Left'; Expected = 'dn A2', 'dn A0', 'dn 25 ext', 'up 25 ext', 'up A0', 'up A2' }
	@{ Keys = '48', 'F24'; Expected = 'dn 30', 'up 30', 'dn 87', 'up 87' }
	@{ Keys = , 'Win'; Expected = 'dn 5B ext', 'up 5B ext' }
	@{ Keys = 'a', 'Foo', 'b'; Expected = $null }
	@{ Keys = 'a', 'Ctrl+B'; Expected = 'dn 41', 'up 41', 'dn A2', 'dn 42', 'up 42', 'up A2'; Run = { & $sendKey -Delay 0 -Keys $case.Keys } }
)

$failed = 0

# ドットソースしても、Send-Key の中の変数や設定が呼び出し側へ漏れないことを確かめる。
$ErrorActionPreference = 'Continue'
. $sendKey
if ($ErrorActionPreference -ne 'Continue' -or (Test-Path variable:alias)) {
	$failed++
	Write-Host 'FAIL  ドットソースで変数が漏れた' -ForegroundColor Red
} else {
	Write-Host 'PASS  ドットソースで変数が漏れない'
}
$ErrorActionPreference = 'Stop'

[KeyHook]::Start()
try {
	foreach ($case in $cases) {
		$errored = $false
		try {
			if ($case.Run) {
				& $case.Run
			} else {
				Send-Key -Delay 0 -Keys $case.Keys
			}
		} catch {
			$errored = $true
		}
		# フックのコールバックは別のスレッドで呼ばれるので、届き終わるのを少し待つ。
		Start-Sleep -Milliseconds 200
		$actual = [KeyHook]::Take()

		if ($null -eq $case.Expected) {
			$ok = $errored -and $actual.Count -eq 0
			$expectedText = '(エラーで止まり、何も届かない)'
		} else {
			$ok = -not $errored -and ($actual -join ', ') -ceq ($case.Expected -join ', ')
			$expectedText = $case.Expected -join ', '
		}

		$label = $case.Keys -join ','
		if ($case.Run) {
			$label += ' (SendKey.ps1 を実行)'
		}
		if ($ok) {
			Write-Host "PASS  $label"
		} else {
			$failed++
			Write-Host "FAIL  $label" -ForegroundColor Red
			Write-Host "  期待: $expectedText"
			Write-Host "  実際: $($actual -join ', ')$(if ($errored) { ' (エラー)' })"
		}
	}
} finally {
	[KeyHook]::Stop()
}

Write-Host "$($cases.Count + 1 - $failed) / $($cases.Count + 1) 件成功"
exit [int]($failed -gt 0)
