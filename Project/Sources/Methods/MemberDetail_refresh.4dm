// MemberDetail_refresh — recomputes the summary card, the member line and the
// graph, and re-syncs the radio buttons (4D radio buttons bind to an integer,
// so the text 性別 is mirrored into two flags).
//
// $form : Object   the Form of the MemberDetail form

#DECLARE($form : Object)

var $latest : cs.MeasurementsEntity
$latest:=$form.person.latestMeasurement()

var $summary : Object
$summary:={date: "-"; temperature: "-"; weight: "-"; bodyFat: "-"; muscleMass: "-"; bmi: "-"; note: ""}
If ($latest#Null)
	$summary.date:=$latest.dayLabel
	$summary.temperature:=Formatted_number($latest.temperature; "##0.0")+" ℃"
	$summary.weight:=Formatted_number($latest.weight; "##0.0")+" kg"
	$summary.bodyFat:=Formatted_number($latest.bodyFat; "##0.0")+" %"
	$summary.muscleMass:=Formatted_number($latest.muscleMass; "##0.0")+" kg"
	$summary.bmi:=Formatted_number($latest.bmi; "##0.0")
	If (Value type($latest.note)=Is text)
		$summary.note:="メモ："+$latest.note
	End if 
End if 
$form.latest:=$summary

$form.memberSub:=$form.person.gender+" ・ 身長 "+Formatted_number($form.person.heightCm; "##0.0")+"cm ・ 記録 "+String($form.list.length)+" 件"
$form.genderIsMale:=($form.person.gender="男性")
$form.genderIsFemale:=($form.person.gender="女性")
$form.yearLabel:=String($form.year)+"年"

MemberDetail_applyChart($form)
MemberDetail_syncSelection($form)
