// MemberDetail_applyChart — rebuilds the SVG graph picture for the current
// mode / metric / year. See Classes/ChartBuilder.4dm.
//
// $form : Object   the Form of the MemberDetail form

#DECLARE($form : Object)

var $data : Object
$data:=MemberDetail_chartData($form.person; $form.mode; $form.metric; $form.year)

var $chart : cs.ChartBuilder
$chart:=cs.ChartBuilder.new()
$form.chartPicture:=$chart.lineChart({width: 520; height: 260; labels: $data.labels; series: $data.series; unit: $data.unit; decimals: $data.decimals})
$form.chartTitle:=$data.title
$form.chartCaption:=Choose($form.mode="year"; "年ごとの平均"; String($form.year)+"年の月ごとの平均")
