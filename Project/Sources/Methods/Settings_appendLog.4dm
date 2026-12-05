// Settings_appendLog — appends one line to 更新ログ, the audit trail that
// FileMaker filled with an auto-enter calculation.
//
// $settings : cs.SettingsEntity
// $before   : Text   title｜company before the change
// $after    : Text   title｜company after the change

#DECLARE($settings : cs.SettingsEntity; $before : Text; $after : Text)

var $cr : Text
$cr:=Char(13)
var $entry : Text
$entry:="変更記録："+String(Current date; "yyyy/MM/dd")+" "+String(Current time; "HH:mm:ss")+" 4D 21.2"+$cr+" → 変更前："+$before+$cr+" → 変更後："+$after
If (String($settings.updateLog)#"")
	$settings.updateLog:=$entry+$cr+$settings.updateLog
Else 
	$settings.updateLog:=$entry
End if 
