// test_all — headless acceptance test for FMP_Health.
//
// Runs the app's own methods against a real data file (no windows, no GUI) and
// prints "PASS ..."/"FAIL ..." plus a SUMMARY line to stderr. See README for
// the command line; dev/run4d.sh wraps it.
//
// It leaves the database as it found it: the member, measurement and settings
// asserted here come from Resources/sampleData.json, and the record inserted
// by the test is deleted again.

#DECLARE($params : Object) : Object

ON ERR CALL("dump_on_err"; ek local)

var $report : Object
$report:={pass: 0; fail: 0; lines: []}

// ---- seeding ---------------------------------------------------------------
var $seeded : Boolean
$seeded:=SeedData(True)
var $personCount : Integer
$personCount:=ds.Persons.all().length
var $measCount : Integer
$measCount:=ds.Measurements.all().length
Test_report($report; "seed"; ($personCount>0); "persons="+String($personCount)+" measurements="+String($measCount)+" seeded="+String($seeded))

// ---- member + computed values ---------------------------------------------
var $person : cs.PersonsEntity
$person:=ds.Persons.query("name = :1"; "板橋 太郎").first()
Test_report($report; "member found"; ($person#Null); "")

If ($person#Null)
	var $latest : cs.MeasurementsEntity
	$latest:=$person.latestMeasurement()
	Test_report($report; "latest measurement"; ($latest#Null); Choose($latest#Null; $latest.dayLabel; "-"))
	Test_report($report; "bmi computed"; ((Round($latest.bmi; 1))>0); String($latest.bmi))
	Test_report($report; "muscle computed"; ((Round($latest.muscleMass; 1))>0); String($latest.muscleMass))
	
	var $thisYear : Integer
	$thisYear:=Year of(Current date)
	var $monthly : Object
	$monthly:=MemberDetail_chartData($person; "month"; "weight"; $thisYear)
	var $values : Collection
	$values:=$monthly.series[0].values
	var $filledCount : Integer
	$filledCount:=0
	var $oneValue : Variant
	For each ($oneValue; $values)
		If (Value type($oneValue)=Is real)
			$filledCount:=$filledCount+1
		End if 
	End for each 
	Test_report($report; "chart month labels"; ($monthly.labels.length=12); "labels="+String($monthly.labels.length))
	Test_report($report; "chart month values"; ($filledCount>0); "filled="+String($filledCount)+"/12")
	
	var $yearly : Object
	$yearly:=MemberDetail_chartData($person; "year"; "fat"; $thisYear)
	Test_report($report; "chart year labels"; ($yearly.labels.length>=1); "labels="+$yearly.labels.join(","))
	
	var $average : Variant
	$average:=Measurements_average($person.measurements; "weight")
	Test_report($report; "average weight"; (Value type($average)=Is real); String($average))
	
	var $bmiAverage : Variant
	$bmiAverage:=Measurements_average($person.measurements; "bmi")
	Test_report($report; "average bmi"; (Value type($bmiAverage)=Is real); String($bmiAverage))
End if 

// ---- member layout driving -------------------------------------------------
var $form : Object
$form:={}
MemberDetail_init($form; $person.ID)
Test_report($report; "detail init"; ($form.list.length>0); "history="+String($form.list.length))
Test_report($report; "detail latest card"; (String($form.latest.weight)#"-"); String($form.latest.weight)+" / "+String($form.latest.bmi))
Test_report($report; "detail chart title"; (String($form.chartTitle)#""); $form.chartTitle)

var $before : Integer
$before:=$form.list.length
MemberDetail_newRecord($form)
$form.edit.weight:=70
$form.edit.bodyFat:=20
$form.edit.temperature:=36.5
var $saved : Boolean
$saved:=MemberDetail_save($form)
Test_report($report; "insert measurement"; ($saved && ($form.list.length=($before+1))); "history="+String($form.list.length))

// drop the record the test itself created: the newest sample row can share the
// same day (the seed shifts 2022-10-31 onto today), so select by ID
var $createdID : Integer
$createdID:=$form.selected.ID
$form.selected:=$form.list.query("ID = :1"; $createdID).first()
var $deleted : Boolean
$deleted:=MemberDetail_delete($form)
Test_report($report; "delete measurement"; ($deleted && ($form.list.length=$before) && (ds.Measurements.get($createdID)=Null)); "history="+String($form.list.length))

// pick an older record the way the history list box does
var $targetID : Integer
$targetID:=$form.list[2].ID
$form.selectedItem:={ID: $targetID}
MemberDetail_select($form)
Test_report($report; "history select"; (($form.selected.ID=$targetID) && (Value type($form.edit.measuredOn)=Is date)); "row 3 = "+String($form.edit.measuredOn))
$form.selectedItem:={ID: $form.list[0].ID}
MemberDetail_select($form)

// ---- member + settings -----------------------------------------------------
var $members : Object
$members:={}
Members_reload($members)
Test_report($report; "member list"; ($members.rows.length>0); "rows="+String($members.rows.length))
Test_report($report; "member list newest"; (String($members.rows[0].latestDate)#"-"); $members.rows[0].latestDate)

var $settings : cs.SettingsEntity
$settings:=CreateSettings(New object)
Test_report($report; "settings"; ($settings#Null); String($settings.systemTitle)+"｜"+String($settings.companyName))

var $settingsForm : Object
$settingsForm:={settings: $settings; editTitle: "健康管理"; editCompany: "サンプル株式会社"}
var $settingsSaved : Boolean
$settingsSaved:=Settings_save($settingsForm)
Test_report($report; "settings save"; $settingsSaved; $settingsForm.status)
Test_report($report; "settings log"; (String($settingsForm.logText)#""); String(Length($settingsForm.logText))+" chars")

// ---- report ----------------------------------------------------------------
var $line : Text
For each ($line; $report.lines)
	LOG EVENT(Into system standard outputs; $line)
End for each 
LOG EVENT(Into system standard outputs; "SUMMARY pass="+String($report.pass)+" fail="+String($report.fail))
QUIT 4D
return $report
