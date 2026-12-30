. "$PSScriptRoot/kit.ps1"
Snapshot 'panel-light' '{}' @{ LANTERNA_LOOK = 'light' }
Snapshot 'panel-dark' '{"strength":0.5}' @{ LANTERNA_LOOK = 'dark' }

$a = OpenNotepad 60 60 420 320; $b = OpenNotepad 520 200 420 320
$before = Picture 'before'
$app = StartApp 'dim' '{"strength":0.6}'; Start-Sleep 3
Front $b; Start-Sleep 1; $p = Picture 'dimmed-behind-b'
Check 'the window in use stays bright' ([math]::Abs((Brightness $p 700 400) - (Brightness $before 700 400)) -lt 12)
$share = (Brightness $p 200 300) / (Brightness $before 200 300)
Check 'the other window is dimmed by 60%' ($share -gt 0.34 -and $share -lt 0.46) "$(Brightness $p 200 300) of $(Brightness $before 200 300)"
Front $a; Start-Sleep 1; $p = Picture 'dimmed-behind-a'
Check 'the light follows' ((Brightness $p 200 300) -gt 1.5 * (Brightness $p 700 400)) "$(Brightness $p 200 300) and $(Brightness $p 700 400)"
[Win]::Click(700, 400); Start-Sleep 1; Check 'clicks go through to the window behind' ([Win]::GetForegroundWindow() -eq $b)
[Win]::Keys(0x11, 0x12, 0x4C); Start-Sleep 1; $p = Picture 'off'
Check 'the shortcut switches it off' ([math]::Abs((Brightness $p 200 300) - (Brightness $before 200 300)) -lt 12)
Check 'the setting is saved' ((Get-Content "$($app.Data)/state.json" | ConvertFrom-Json).on -eq $false)
StopApp $app

$app = StartApp 'panel' '{}' @{ LANTERNA_PANEL = '1'; LANTERNA_KEEP = '1' }; Start-Sleep 3; Picture 'panel-on-desktop' | Out-Null
Check 'the panel opens' ([bool]([Win]::Of($app.Id) | Where-Object { [Win]::Title($_) -eq 'Lanterna' }))
Finish
