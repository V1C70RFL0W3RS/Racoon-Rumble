param([string]$Exe, [string]$Game, [string]$OutDir, [int[]]$Times)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W { [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 public struct RECT { public int L, T, R, B; } }
"@
Add-Type -AssemblyName System.Drawing
[W]::SetProcessDPIAware() | Out-Null
$p = Start-Process -FilePath $Exe -ArgumentList "-game `"$Game`"" -WorkingDirectory (Split-Path $Game) -PassThru
$start = Get-Date
foreach ($t in $Times) {
  while (((Get-Date) - $start).TotalMilliseconds -lt $t) { Start-Sleep -Milliseconds 50 }
  $p.Refresh(); $h = $p.MainWindowHandle
  if ($h -eq [IntPtr]::Zero) { "sin ventana $t"; continue }
  $r = New-Object W+RECT; [W]::GetClientRect($h, [ref]$r) | Out-Null
  $bmp = New-Object System.Drawing.Bitmap ([Math]::Max(1,$r.R)), ([Math]::Max(1,$r.B))
  $g = [System.Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc()
  [W]::PrintWindow($h, $dc, 3) | Out-Null; $g.ReleaseHdc($dc); $g.Dispose()
  $bmp.Save("$OutDir\cap_$t.png"); $bmp.Dispose(); "ok $t"
}
Stop-Process -Id $p.Id -Force
