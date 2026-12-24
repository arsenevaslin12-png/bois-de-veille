# Lancer depuis la racine de la mission. Les releves systeme sont anonymes.
$ErrorActionPreference = 'Stop'
if (Get-Process -Name 'Godot*','Bois de Veille' -ErrorAction SilentlyContinue) {throw 'Une autre instance de jeu est ouverte.'}
function Lire-ChargeGraphique {
    $jeu = 0
    $tiers = 0
    $bureau = 0
    $moteurs = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -Filter 'UtilizationPercentage > 0'
    foreach ($ligne in $moteurs) {
        if ($ligne.Name -notmatch 'pid_(\d+)') {continue}
        $proc = Get-Process -Id ([int]$matches[1]) -ErrorAction SilentlyContinue
        if (!$proc) {continue}
        $charge = [int]$ligne.UtilizationPercentage
        if ($proc.ProcessName -like 'Godot*') {$jeu=[Math]::Max($jeu,$charge)}
        elseif ($proc.ProcessName -in @('dwm','System','csrss','explorer','ShellExperienceHost')) {$bureau=[Math]::Max($bureau,$charge)}
        else {$tiers=[Math]::Max($tiers,$charge)}
    }
    return ('{0}   {1}   {2}   {3}' -f (Get-Date -Format 'HH:mm:ss'),$jeu,$bureau,$tiers)
}
$mesures = [System.Collections.Generic.List[string]]::new()
$mesures.Add((Get-Date -Format o))
$mesures.Add(('Carte avant essai : '+(& nvidia-smi --query-gpu=name,utilization.gpu,memory.used --format=csv,noheader)))
$mesures.Add('Heure   Godot   Bureau   Autres (moteur le plus utilise en %)')
$mesures.Add((Lire-ChargeGraphique))
$racine = (Get-Location).Path
$exec = Start-Process -FilePath (Get-Command bash).Source -WorkingDirectory $racine -WindowStyle Hidden -ArgumentList @('work/essai.sh','fluidite') -RedirectStandardOutput (Join-Path $racine 'work/tests/mesure-stdout.txt') -RedirectStandardError (Join-Path $racine 'work/tests/mesure-stderr.txt') -PassThru
while (!$exec.HasExited) {
    Start-Sleep -Milliseconds 1800
    $mesures.Add((Lire-ChargeGraphique))
    $exec.Refresh()
}
$exec.WaitForExit()
$mesures | Set-Content -LiteralPath 'work/tests/contexte-gpu.txt' -Encoding UTF8
$mesures
Get-Content -LiteralPath 'work/tests/fluidite.log' -Tail 10 -Encoding UTF8
if ($exec.ExitCode -ne 0) {throw 'Echec du test de fluidite.'}
