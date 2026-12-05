// MemberDetail — member layout (FileMaker "会員 - 健康管理").

Case of 
	: (FORM Event.code=On Load)
		MemberDetail_init(Form; Form.personID)
End case 
