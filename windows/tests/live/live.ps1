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
$share = (Brightness $p 700 400) / (Brightness $before 700 400)
Check 'the light follows' ([math]::Abs((Brightness $p 200 300) - (Brightness $before 200 300)) -lt 12 -and $share -gt 0.34 -and $share -lt 0.46) "$(Brightness $p 200 300) and $(Brightness $p 700 400)"
[Win]::Click(700, 400); Start-Sleep 1; Check 'clicks go through to the window behind' ([Win]::GetForegroundWindow() -eq $b)
[Win]::Keys(0x11, 0x12, 0x4C); Start-Sleep 1; $p = Picture 'off'
Check 'the shortcut switches it off' ([math]::Abs((Brightness $p 200 300) - (Brightness $before 200 300)) -lt 12)
Check 'the setting is saved' ((Get-Content "$($app.Data)/state.json" | ConvertFrom-Json).on -eq $false)
TrayPicture $app 'tray-off'; StopApp $app

# Mensola's file, in the shape that Mensola writes it.
$until = [DateTimeOffset]::Now.AddMinutes(25).ToUnixTimeMilliseconds()
[IO.File]::WriteAllText("$Out/mensola.json", "{`"data`":{`"focus`":{`"running`":true,`"endsAt`":$until}}}")
$app = StartApp 'focus' '{"strength":0.2,"focusStrength":0.7}' @{ LANTERNA_MENSOLA = "$Out/mensola.json" }; Start-Sleep 3; Front $b; Start-Sleep 1; $p = Picture 'focus-session'
$share = (Brightness $p 200 300) / (Brightness $before 200 300); Check 'darker during a focus session' ($share -gt 0.24 -and $share -lt 0.36) $share
[IO.File]::WriteAllText("$Out/mensola.json", '{"data":{"focus":{"running":false,"endsAt":0}}}'); Start-Sleep 5; $p = Picture 'focus-over'
$share = (Brightness $p 200 300) / (Brightness $before 200 300); Check 'lighter when it ends' ($share -gt 0.74 -and $share -lt 0.86) $share
TrayPicture $app 'tray-on'; StopApp $app

$app = StartApp 'panel' '{}' @{ LANTERNA_PANEL = '1'; LANTERNA_KEEP = '1' }; Start-Sleep 3; Picture 'panel-on-desktop' | Out-Null
Check 'the panel opens' ([bool]([Win]::Of($app.Id) | Where-Object { [Win]::Title($_) -eq 'Lanterna' }))
StopApp $app
LikeAPerson
Finish
