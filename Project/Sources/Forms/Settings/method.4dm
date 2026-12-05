// Settings — システム設定 (FileMaker systemDefault layout).

Case of 
	: (FORM Event.code=On Load)
		Form.settings:=CreateSettings(New object)
		Form.editTitle:=Form.settings.systemTitle
		Form.editCompany:=Form.settings.companyName
		Form.logText:=Form.settings.updateLog
		Form.status:=""
End case 
