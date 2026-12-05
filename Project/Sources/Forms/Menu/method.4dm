// Menu — launcher (FileMaker opening screen of app0116).

Case of 
	: (FORM Event.code=On Load)
		var $settings : cs.SettingsEntity
		$settings:=CreateSettings(New object)
		Form.companyName:=$settings.companyName
		Form.appTitle:=$settings.systemTitle
End case 
