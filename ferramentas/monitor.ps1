# Monitor de diagnóstico: a cada N s registra CPU do Ras.exe e filhos, arquivos novos e todas as janelas (inclusive ocultas).
# Uso: powershell -File monitor.ps1 -Pasta C:\r -Saida logs\monitor.txt -Segundos 600 -Passo 20
param([string]$Pasta, [string]$Saida, [int]$Segundos = 600, [int]$Passo = 20)
$ErrorActionPreference = 'Continue'
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class Jan {
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  public static List<string> Lista(HashSet<uint> pids) {
    var r = new List<string>();
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p);
      if (pids.Contains(p)) { var s = new StringBuilder(256); GetWindowText(h, s, 256);
        r.Add(p + " vis=" + IsWindowVisible(h) + " '" + s + "'"); } return true; }, IntPtr.Zero);
    return r; } }
"@
$t0 = Get-Date
while (((Get-Date) - $t0).TotalSeconds -lt $Segundos) {
  $s = [int]((Get-Date) - $t0).TotalSeconds
  $todos = Get-CimInstance Win32_Process
  $ras = $todos | Where-Object { $_.Name -match '^(Ras|RasMapper|RasProcess|RasGeomPreprocess|RasUnsteady|RasMapperLib).*\.exe$' -or $_.ExecutablePath -like '*HEC-RAS*' }
  $ids = @($ras | ForEach-Object { $_.ProcessId })
  $filhos = $todos | Where-Object { $ids -contains $_.ParentProcessId }
  "---- +${s}s" | Add-Content $Saida
  foreach ($p in @($ras) + @($filhos) | Sort-Object ProcessId -Unique) {
    $pp = Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue
    "  proc $($p.ProcessId) pai=$($p.ParentProcessId) $($p.Name) cpu=$([int]$pp.CPU)s mem=$([int]($pp.WorkingSet64/1MB))MB thr=$($pp.Threads.Count) cmd=$($p.CommandLine)" | Add-Content $Saida
  }
  $set = New-Object 'System.Collections.Generic.HashSet[uint32]'; foreach ($i in @($ras) + @($filhos)) { [void]$set.Add([uint32]$i.ProcessId) }
  foreach ($w in [Jan]::Lista($set)) { "  jan $w" | Add-Content $Saida }
  Get-ChildItem $Pasta, $env:TEMP -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $t0 } |
    ForEach-Object { "  arq $($_.FullName) $($_.Length)" } | Select-Object -First 40 | Add-Content $Saida
  Start-Sleep $Passo
}
