// Settings_save — writes the branding and records the change in 更新ログ.
//
// $form : Object   the Form of the Settings form
// Returns Boolean  True when the record was written

#DECLARE($form : Object) : Boolean

var $settings : cs.SettingsEntity
$settings:=$form.settings
If ($settings=Null)
	return False
End if 

var $before : Text
$before:=String($settings.systemTitle)+"｜"+String($settings.companyName)
$settings.systemTitle:=String($form.editTitle)
$settings.companyName:=String($form.editCompany)
If ($before#($settings.systemTitle+"｜"+$settings.companyName))
	Settings_appendLog($settings; $before; $settings.systemTitle+"｜"+$settings.companyName)
End if 

var $status : Object
$status:=$settings.save()
If ($status.success=False)
	$form.status:="保存できませんでした："+String($status.statusText)
	return False
End if 

$form.status:="設定を保存しました"
$form.logText:=$settings.updateLog
return True
