// MemberDetail_chartData — aggregates one member's measurements for the graph.
//
// FileMaker displayed 月別 / 年別 graphs of the health values on the member
// layout. The port keeps both modes and adds a metric picker, because all
// four readings share the same layout (the FileMaker chart object plotted
// one series at a time too).
//
// IN  $person : cs.PersonsEntity
//     $mode   : "month" | "year"
//     $metric : "weight" | "fat" | "muscle" | "bmi"
//     $year   : Integer, the year shown in "month" mode
// OUT Object {labels: Collection; series: Collection; unit: Text; decimals: Integer; title: Text}
//
// A month with no measurement stays Null, so the line breaks instead of
// dropping to zero.

#DECLARE($person : cs.PersonsEntity; $mode : Text; $metric : Text; $year : Integer) : Object

var $unit : Text
var $decimals : Integer
var $name : Text
var $color : Text
Case of 
	: ($metric="fat")
		$name:="体脂肪率"
		$unit:="%"
		$decimals:=1
		$color:="#E8590C"
	: ($metric="muscle")
		$name:="筋肉量"
		$unit:="kg"
		$decimals:=1
		$color:="#0CA678"
	: ($metric="bmi")
		$name:="BMI"
		$unit:=""
		$decimals:=1
		$color:="#7048E8"
	Else 
		$name:="体重"
		$unit:="kg"
		$decimals:=1
		$color:="#2F54E5"
End case 

var $labels : Collection
$labels:=[]
var $values : Collection
$values:=[]
var $selection : cs.MeasurementsSelection
$selection:=$person.measurements

If ($mode="year")
	var $years : Collection
	$years:=[]
	var $m : cs.MeasurementsEntity
	For each ($m; $selection)
		var $yearValue : Integer
		$yearValue:=Year of($m.measuredOn)
		If (Position(String($yearValue); ","+$years.join(",")+",")=0)
			$years.push($yearValue)
		End if 
	End for each 
	$years:=$years.sort()
	var $y : Integer
	For each ($y; $years)
		$labels.push(String($y))
		var $inYear : cs.MeasurementsSelection
		$inYear:=$selection.query("measuredOn >= :1 AND measuredOn <= :2"; Date(String($y)+"-01-01"); Date(String($y)+"-12-31"))
		$values.push(Measurements_average($inYear; $metric))
	End for each 
Else 
	var $i : Integer
	For ($i; 1; 12)
		$labels.push(String($i)+"月")
		var $from : Date
		$from:=Add to date(Date(String($year)+"-01-01"); 0; ($i-1); 0)
		var $to : Date
		$to:=Add to date($from; 0; 1; -1)
		var $inMonth : cs.MeasurementsSelection
		$inMonth:=$selection.query("measuredOn >= :1 AND measuredOn <= :2"; $from; $to)
		$values.push(Measurements_average($inMonth; $metric))
	End for 
End if 

var $title : Text
If ($mode="year")
	$title:=$name+"（年別平均）"
Else 
	$title:=$name+"（"+String($year)+"年 月別平均）"
End if 

var $seriesItem : Object
$seriesItem:={name: $name; color: $color; values: $values}
var $series : Collection
$series:=[]
$series.push($seriesItem)

return {labels: $labels; series: $series; unit: $unit; decimals: $decimals; title: $title}
