// CreateSettings — returns the single Settings record (FileMaker
// systemDefault), creating it with the sample branding when it is missing.
//
// Optional $values {systemTitle; companyName} overrides the stored text.
// The port drops the container logo (unrecoverable) and the four
// 作成/修正 framework columns, but keeps 更新ログ as an audit trail written by
// Settings_save.

#DECLARE($values : Object) : cs.SettingsEntity

var $settings : cs.SettingsEntity
$settings:=ds.Settings.all().first()
If ($settings=Null)
	$settings:=ds.Settings.new()
	$settings.systemTitle:="健康管理"
	$settings.companyName:="サンプル株式会社"
	$settings.updateLog:="変更記録："+String(Current date; "yyyy/MM/dd")+" "+String(Current time; "HH:mm:ss")+" 初期設定 → "+$settings.systemTitle+"｜"+$settings.companyName
	$settings.save()
End if 

If (Count parameters>0)
	If (Value type($values.systemTitle)=Is text)
		$settings.systemTitle:=$values.systemTitle
	End if 
	If (Value type($values.companyName)=Is text)
		$settings.companyName:=$values.companyName
	End if 
	$settings.save()
End if 

return $settings
