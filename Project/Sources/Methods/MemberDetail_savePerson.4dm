// MemberDetail_savePerson — writes 名前 / 性別 / 身長 (会員情報を保存).
//
// The BMI of every measurement depends on the height, so the chart and the
// summary are recomputed after the save. For a member added through 新規会員
// this is the moment the record is created, so the history list is loaded here
// for the first time and the form stops being "new".
//
// $form : Object   the Form of the MemberDetail form
// Returns Boolean  True when the member was written

#DECLARE($form : Object) : Boolean

var $wasNew : Boolean
$wasNew:=($form.isNew=True)

var $status : Object
$status:=$form.person.save()
If ($status.success=False)
	$form.status:="会員情報を保存できませんでした："+String($status.statusText)
	return False
End if 

$form.isNew:=False
If ($wasNew)
	$form.list:=Measurements_of($form.person.ID)
	$form.selected:=$form.list.first()
	$form.status:="会員を登録しました"
Else 
	$form.status:="会員情報を保存しました"
End if 
MemberDetail_refresh($form)
return True
