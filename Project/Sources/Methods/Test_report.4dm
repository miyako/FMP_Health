//%attributes = {"invisible":true}
// Test_report — records one assertion of test_all and keeps the line for the
// final stderr dump. Separate method because 4D project methods cannot declare
// `local Function` (only classes and form methods can).

#DECLARE($report : Object; $name : Text; $condition : Boolean; $detail : Text)

var $line : Text
If ($condition)
	$report.pass:=$report.pass+1
	$line:="PASS "+$name
Else 
	$report.fail:=$report.fail+1
	$line:="FAIL "+$name
End if 
If ($detail#"")
	$line:=$line+" ("+$detail+")"
End if 
$report.lines.push($line)
