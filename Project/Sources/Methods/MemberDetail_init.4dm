// MemberDetail_init — prepares the Form object of the member layout.
//
// The FileMaker layout "会員 - 健康管理" showed the member's identity, the
// latest readings and a graph on the left, and the measurement editor on the
// right. The port keeps that split and drives it from one Form object.
//
// IN/OUT $form : Object   the Form of the MemberDetail form
//        $personID : Integer

#DECLARE($form : Object; $personID : Integer)

$form.person:=ds.Persons.get($personID)
If ($form.person=Null)
	$form.status:="会員が見つかりません"
	return 
End if 

$form.mode:="month"
$form.metric:="weight"
$form.list:=Measurements_of($personID)
$form.selected:=$form.list.first()

$form.year:=Year of(Current date)
If ($form.selected#Null)
	$form.year:=Year of($form.selected.measuredOn)
End if 

$form.status:=""
MemberDetail_refresh($form)
