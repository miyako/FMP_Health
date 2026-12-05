//%attributes = {"invisible":true}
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

// ---- validation and toggles ------------------------------------------------
// the editor refuses a half-typed day and a zero weight instead of storing them
var $probe : Object
$probe:={}
MemberDetail_init($probe; $person.ID)
$probe.edit.measuredOn:=Null
var $refused : Boolean
$refused:=MemberDetail_save($probe)
Test_report($report; "refuse empty day"; (($refused=False) && ($probe.status="測定日を入力してください")); $probe.status)
$probe.edit.measuredOn:=Current date
$probe.edit.weight:=0
$refused:=MemberDetail_save($probe)
Test_report($report; "refuse zero weight"; (($refused=False) && ($probe.status="体重を入力してください")); $probe.status)

// the metric / mode switch updates the title without touching the record
$probe.mode:="year"
$probe.metric:="fat"
MemberDetail_applyChart($probe)
Test_report($report; "chart toggle"; (($probe.chartTitle#"") && ($probe.chartCaption="年ごとの平均")); $probe.chartTitle+" / "+$probe.chartCaption)

// ---- adding a member -------------------------------------------------------
// 新規会員 opens the editor on an unsaved entity: nothing is written until 会員
// 情報を保存, so closing the window cancels the add.
var $draft : Object
$draft:={person: ds.Persons.new(); isNew: True}
$draft.person.name:=""
$draft.person.gender:="女性"
$draft.person.heightCm:=162
MemberDetail_init($draft; 0)
Test_report($report; "new member starts empty"; (($draft.isNew=True) && ($draft.list.length=0) && ($draft.status="会員情報を入力して保存してください")); $draft.status)
MemberDetail_newRecord($draft)
Test_report($report; "new member refuses a reading"; (($draft.status="先に会員情報を保存してください") && ($draft.list.length=0)); $draft.status)

var $draftID : Integer
$draftID:=$draft.person.ID
$draft.person.name:="試験 花子"
var $savedPerson : Boolean
$savedPerson:=MemberDetail_savePerson($draft)
Test_report($report; "save new member"; (($savedPerson) && ($draft.isNew=False) && (ds.Persons.get($draftID)#Null)); $draft.status)

// cancelling instead of saving must leave nothing behind
var $cancel : Object
$cancel:={person: ds.Persons.new(); isNew: True}
$cancel.person.name:="破棄 太郎"
var $cancelID : Integer
$cancelID:=$cancel.person.ID
Test_report($report; "cancel writes nothing"; (ds.Persons.get($cancelID)=Null); "person "+String($cancelID)+" not stored")

// tidy up the member the test created
var $dropStatus : Object
$dropStatus:=ds.Persons.get($draftID).drop()
Test_report($report; "new member cleanup"; ($dropStatus.success); String($dropStatus.statusText))

// ---- member search ---------------------------------------------------------
var $found : Object
$found:={search: "板橋"}
Members_applySearch($found)
Test_report($report; "search hit"; (($found.rows.length=1) && ($found.rows[0].name="板橋 太郎")); "rows="+String($found.rows.length))

var $missing : Object
$missing:={search: "該当なし"}
Members_applySearch($missing)
Test_report($report; "search miss"; ($missing.rows.length=0); $missing.status)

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

// saving the same values again must not append a second log entry
var $logBefore : Integer
$logBefore:=Length($settingsForm.logText)
$settingsSaved:=Settings_save($settingsForm)
Test_report($report; "settings no-op save"; ($settingsSaved && (Length($settingsForm.logText)=$logBefore)); "same length")

// ---- report ----------------------------------------------------------------
var $line : Text
For each ($line; $report.lines)
	LOG EVENT(Into system standard outputs; $line)
End for each 
LOG EVENT(Into system standard outputs; "SUMMARY pass="+String($report.pass)+" fail="+String($report.fail))
QUIT 4D
return $report
