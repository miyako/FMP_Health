//%attributes = {"invisible":true}
// Form-data factory for dialog_screenshot_with_data: returns the object the
// member form needs before its On Load runs. Only MemberDetail carries state
// across the DIALOG boundary; every other form initialises itself.

#DECLARE($formName : Text) : Object

var $form : Object
$form:={}

If ($formName="MemberDetail")
	var $person : cs.PersonsEntity
	$person:=ds.Persons.query("name = :1"; "板橋 太郎").first()
	If ($person#Null)
		$form.personID:=$person.ID
	End If 
End if 

return $form
