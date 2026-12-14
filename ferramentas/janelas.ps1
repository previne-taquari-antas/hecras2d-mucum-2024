# Vigia as janelas de um processo (e diálogos do sistema), registra textos, tira fotos da tela e
# clica em botões de aceite/confirmação. Uso: . .\janelas.ps1; Vigiar-Janelas -Proc $p -Segundos 120 -Prefixo x [-Fechar]
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms, System.Drawing

function Foto-Tela([string]$arq) {
  try {
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
    $bmp.Save($arq, [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
  } catch { "foto falhou: $_" }
}

function Textos-Janela($el) {
  $c = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::IsControlElementProperty, $true)
  $out = @()
  try { foreach ($x in $el.FindAll([System.Windows.Automation.TreeScope]::Descendants, $c)) {
      $n = $x.Current.Name; if ($n) { $out += "  [$($x.Current.ControlType.ProgrammaticName -replace 'ControlType.','')] $n" } } } catch {}
  $out | Select-Object -First 60
}

$global:BOTOES = @('Next ...', 'Next', 'Finish', 'I Agree', 'Agree', 'Accept', 'I Accept', 'Yes', 'OK', 'Ok', 'Continue', 'Sim', 'Aceitar')

function Vigiar-Janelas($Proc, [int]$Segundos, [string]$Prefixo, [switch]$Fechar) {
  $root = [System.Windows.Automation.AutomationElement]::RootElement
  $tw = [System.Windows.Automation.TreeScope]::Children
  $vistos = @{}
  $t0 = Get-Date; $k = 0
  while (((Get-Date) - $t0).TotalSeconds -lt $Segundos -and -not $Proc.HasExited) {
    Start-Sleep -Seconds 5; $k++
    $jan = $root.FindAll($tw, [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($j in $jan) {
      try { $pid_ = $j.Current.ProcessId; $nome = $j.Current.Name } catch { continue }
      if ($null -eq $pid_) { continue }
      $pn = (Get-Process -Id $pid_ -ErrorAction SilentlyContinue).ProcessName
      if ($pn -notmatch 'Ras|HEC|Rasmapper|RasProcess|dotnet|WerFault|msiexec') { continue }
      $chave = "$pid_|$nome"
      if (-not $vistos.ContainsKey($chave)) {
        $vistos[$chave] = 1
        $t = [int]((Get-Date) - $t0).TotalSeconds
        "[$Prefixo +${t}s] JANELA '$nome' ($pn $pid_)" | Tee-Object -Append logs\janelas.txt
        Textos-Janela $j | Tee-Object -Append logs\janelas.txt
        Foto-Tela ("logs\telas\{0}_{1:D3}.png" -f $Prefixo, $k)
      }
      # termos de uso (TCU): marca "I agree to the above..." e depois clica "Next"
      $cr = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::RadioButton)
      foreach ($r in $j.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cr)) {
        if ($r.Current.Name -like 'I agree*') {
          try { $r.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern).Select()
                "[$Prefixo] MARQUEI '$($r.Current.Name)' em '$nome'" | Tee-Object -Append logs\janelas.txt; Start-Sleep 1 } catch { "radio falhou: $_" | Tee-Object -Append logs\janelas.txt }
        }
      }
      # diálogos (janela não principal): tenta clicar em aceite/ok
      $cb = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
      foreach ($b in $j.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cb)) {
        if ($global:BOTOES -contains $b.Current.Name.Trim()) {
          try { $b.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
                "[$Prefixo] CLIQUEI '$($b.Current.Name)' em '$nome'" | Tee-Object -Append logs\janelas.txt; Start-Sleep 2
                Foto-Tela ("logs\telas\{0}_{1:D3}_pos.png" -f $Prefixo, $k) } catch {}
        }
      }
    }
    if ($k % 24 -eq 0) { Foto-Tela ("logs\telas\{0}_{1:D3}_periodica.png" -f $Prefixo, $k) }
  }
  if (-not $Proc.HasExited) { "[$Prefixo] ainda aberto após ${Segundos}s" | Tee-Object -Append logs\janelas.txt; Foto-Tela "logs\telas\${Prefixo}_final.png"
    if ($Fechar -or $true) { Stop-Process -Id $Proc.Id -Force -ErrorAction SilentlyContinue } }
  else { "[$Prefixo] processo terminou, exit=$($Proc.ExitCode)" | Tee-Object -Append logs\janelas.txt }
}
