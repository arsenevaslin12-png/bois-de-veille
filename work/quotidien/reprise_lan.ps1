$ErrorActionPreference = 'Stop'
$racine = (Resolve-Path -LiteralPath "$PSScriptRoot\..\..").Path
$moteur = Join-Path $racine 'work\moteur\Godot_v4.8-stable_win64_console.exe'
foreach ($phase in @("ecrire","relire")) {
    $marque = [System.IO.Path]::Combine($PSScriptRoot, ([System.Guid]::NewGuid().ToString() + ".pret"))
    $taches = @()
    foreach ($role in @("hote","invite")) {
        $d = (New-Item -Path (Join-Path $PSScriptRoot "lan-$role") -ItemType Directory -Force).FullName
        $env:APPDATA=$d
        $env:LOCALAPPDATA=$d
        $env:TEMP=$d
        $env:TMP=$d
        $l = Join-Path $d "$phase.log"
        $options = @("--headless","--max-fps","40","--path", "$racine\jeu", "--log-file", $l, "--script", "$PSScriptRoot\reprise_lan.gd", "--", "--phase=$phase", "--role=$role", "--marque=$marque")
        $processus = Start-Process -FilePath $moteur -ArgumentList $options -WindowStyle Hidden -PassThru
        $taches += [PSCustomObject]@{ Tache = $processus; Log = $l }
    }
    $echec=$false
    foreach ($t in $taches) {
        $t.Tache.WaitForExit()
        Get-Content -LiteralPath $t.Log -Encoding UTF8 | Select-String 'OK |ECHEC|Session|FIN |SCRIPT ERROR|ERROR:'
        if ($t.Tache.ExitCode -ne 0 -or (Select-String -LiteralPath $t.Log -Pattern "SCRIPT ERROR|ERROR:|ECHEC")) { $echec=$true }
    }
    if ($echec) { exit 1 }
}
