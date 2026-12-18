<#
.SYNOPSIS
Send-Key 関数を定義し、ドットソースでなく実行されたときは引数をそのまま渡して Send-Key を呼ぶ。

.DESCRIPTION
引数の意味は Get-Help Send-Key で見られる。

.EXAMPLE
./SendKey.ps1 H,E,L,L,O,Enter

.EXAMPLE
. ./SendKey.ps1
Send-Key -Delay 1 Ctrl+A,Ctrl+C
#>
param(
	[string[]] $Keys,
	[double] $Delay
)

function Send-Key {
	<#
	.SYNOPSIS
	指定したキーを SendInput で順に押して離す。

	.PARAMETER Keys
	送るキー。
	System.Windows.Forms.Keys の名前 (Enter、F5、Left など) か仮想キーコードの数値で書き、1 文字の英数字はその文字のキーになる。
	Ctrl+C のように + でつなぐと、まとめて押してから逆の順に離す。

	.PARAMETER Delay
	送り始めるまでの秒数で、この間に送り先のウィンドウへフォーカスを移す。
	既定値は 3 秒。

	.EXAMPLE
	Send-Key H,E,L,L,O,Enter

	.EXAMPLE
	Send-Key -Delay 1 Ctrl+A,Ctrl+C
	#>
	param(
		[Parameter(Mandatory)]
		[string[]] $Keys,
		[double] $Delay = 3
	)

	$ErrorActionPreference = 'Stop'

	# C# のコンパイルに 1 秒近くかかり、プロファイルの読み込みが遅くなるので、初めて呼ばれた時に型を定義する。
	if (-not ('SendKey' -as [type])) {
		Add-Type -AssemblyName System.Windows.Forms

		Add-Type -MemberDefinition @'
const uint INPUT_KEYBOARD = 1;
const uint KEYEVENTF_EXTENDEDKEY = 0x0001;
const uint KEYEVENTF_KEYUP = 0x0002;

struct KEYBDINPUT
{
	public ushort wVk;
	public ushort wScan;
	public uint dwFlags;
	public uint time;
	public IntPtr dwExtraInfo;
	// INPUT の共用体で最大の MOUSEINPUT と大きさを揃える埋め草で、x86 と x64 のどちらでも 8 バイト足りない。
	uint pad1, pad2;
}

struct INPUT
{
	public uint type;
	public KEYBDINPUT ki;
}

[DllImport("user32.dll", SetLastError = true)]
static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

static INPUT Input(ushort vKey, uint flags)
{
	// PageUp から Delete まで (矢印キーを含む) と Win キーは、拡張キーとして送らないとテンキー側のキーとして扱われる。
	if ((vKey >= 0x21 && vKey <= 0x2E) || vKey == 0x5B || vKey == 0x5C)
		flags |= KEYEVENTF_EXTENDEDKEY;
	var input = new INPUT();
	input.type = INPUT_KEYBOARD;
	input.ki.wVk = vKey;
	input.ki.dwFlags = flags;
	return input;
}

// 1 回の SendInput で送るので、押してから離すまでの間に他の入力が割り込まない。
public static void Press(ushort[] vKeys)
{
	int n = vKeys.Length;
	var inputs = new INPUT[n * 2];
	for (int i = 0; i < n; i++)
	{
		inputs[i] = Input(vKeys[i], 0);
		inputs[n * 2 - 1 - i] = Input(vKeys[i], KEYEVENTF_KEYUP);
	}
	if (SendInput((uint) inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT))) != inputs.Length)
		throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
}
'@ -Name SendKey -Namespace '' -IgnoreWarnings
	}

	$alias = @{ Ctrl = 'ControlKey'; Shift = 'ShiftKey'; Alt = 'Menu'; Win = 'LWin' }

	# 送る前に全てのキー名を変換し、名前の誤りで途中まで送ってしまうことを防ぐ。
	$chords = @(foreach ($k in $Keys) {
		$vKeys = foreach ($name in $k -split '\+') {
			if ($name -match '^[0-9A-Za-z]$') {
				# 英数字の仮想キーコードは大文字の文字コードと同じ。
				[uint16][char]$name.ToUpper()
			} elseif ($alias.ContainsKey($name)) {
				[uint16][System.Windows.Forms.Keys]$alias[$name]
			} else {
				[uint16][System.Windows.Forms.Keys]$name
			}
		}
		, [uint16[]]$vKeys
	})

	Start-Sleep -Seconds $Delay

	foreach ($c in $chords) {
		[SendKey]::Press($c)
	}
}

if ($MyInvocation.InvocationName -ne '.') {
	Send-Key @PSBoundParameters
}
