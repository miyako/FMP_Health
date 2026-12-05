// MemberDetail_init — prepares the Form object of the member layout.
//
// The FileMaker layout "会員 - 健康管理" showed the member's identity, the
// latest readings and a graph on the left, and the measurement editor on the
// right. The port keeps that split and drives it from one Form object.
//
// Two entry points: the member list passes {personID}, 新規会員 passes
// {person; isNew} with an entity that is not written until 会員情報を保存 is
// pressed, so closing the window leaves no record behind.
//
// IN/OUT $form : Object   the Form of the MemberDetail form
//        $personID : Integer

#DECLARE($form : Object; $personID : Integer)

If (Value type($form.person)=Is object)
	// coming from 新規会員: keep the unsaved entity the caller prepared
	$form.isNew:=True
Else 
	$form.person:=ds.Persons.get($personID)
End if 

If ($form.person=Null)
	$form.status:="会員が見つかりません"
	return 
End if 

$form.mode:="month"
$form.metric:="weight"
If ($form.isNew=True)
	// nothing to list, graph or average yet
	$form.list:=ds.Measurements.newSelection()
Else 
	$form.list:=Measurements_of($form.person.ID)
End if 
$form.selected:=$form.list.first()

$form.year:=Year of(Current date)
If ($form.selected#Null)
	$form.year:=Year of($form.selected.measuredOn)
End if 

$form.status:=Choose($form.isNew=True; "会員情報を入力して保存してください"; "")
MemberDetail_refresh($form)
