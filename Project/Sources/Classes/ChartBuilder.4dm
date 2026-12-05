// ChartBuilder — renders a line chart as an SVG picture.
//
// FileMaker drew the sample's graphs with its built-in chart object. 4D has a
// graph object too, but it is not expressible in .4DForm JSON, so the port
// draws the chart itself and hands the result to an SVG picture
// (SVG EXPORT TO PICTURE + `dataSourceTypeHint: "picture"` on the form object).
//
// Usage:
//     var $chart : cs.ChartBuilder
//     $chart:=cs.ChartBuilder.new()
//     Form.chartPicture:=$chart.lineChart({labels: $labels; series: $series; unit: "%"})
//
// $config keys
//     width, height   canvas in points (default 520 x 280)
//     labels          Collection of x labels (Text)
//     series          Collection of {name: Text; color: Text; values: Collection of Real/Null}
//     unit            appended to the y axis labels (Text, default "")
//     decimals        decimals in the y axis labels (Integer, default 1)
//
// Notes
//     * A Null value in a series breaks the line (a gap), it is not a zero.
//     * 4D evaluates arithmetic left to right with no precedence: every
//       coordinate below parenthesises its sub-expressions (4dlang pitfalls).
//     * SVG EXPORT TO PICTURE produces an empty picture under tool4d (no GUI,
//       no SVG engine). Charts therefore appear in captures taken with full
//       4D; headless runs assert on the chart *data*, not on the picture.
//     * Min/Max with a Variant operand does not compile ("Impossible to cast
//       Real to Array<Variant>"), hence the explicit comparisons below.

Class constructor

Function lineChart($config : Object) : Picture

	var $width : Integer
	var $height : Integer
	$width:=520
	$height:=280
	If (Value type($config.width)=Is longint)
		$width:=$config.width
	End if 
	If (Value type($config.height)=Is longint)
		$height:=$config.height
	End if 
	var $unit : Text
	$unit:=String($config.unit)
	var $decimals : Integer
	$decimals:=1
	If (Value type($config.decimals)=Is longint)
		$decimals:=$config.decimals
	End if 
	var $labels : Collection
	$labels:=$config.labels
	If ($labels=Null)
		$labels:=[]
	End if 
	var $series : Collection
	$series:=$config.series
	If ($series=Null)
		$series:=[]
	End if 

	// ---- range -----------------------------------------------------------
	var $min : Real
	var $max : Real
	var $found : Boolean
	$found:=False
	var $s : Object
	var $v : Variant
	For each ($s; $series)
		For each ($v; $s.values)
			If (Value type($v)=Is real)
				If (Not($found))
					$min:=$v
					$max:=$v
					$found:=True
				Else 
					If ($v<$min)
						$min:=$v
					End if 
					If ($v>$max)
						$max:=$v
					End if 
				End if 
			End if 
		End for each 
	End for each 
	If (Not($found))
		$min:=0
		$max:=1
	End if 
	If ($min=$max)
		$min:=($min-1)
		$max:=($max+1)
	End if 
	var $pad : Real
	$pad:=($max-$min)*0.1
	$min:=($min-$pad)
	$max:=($max+$pad)

	// ---- geometry (4D has no operator precedence: parenthesise) -----------
	var $left; $right; $top; $bottom : Real
	$left:=62
	$right:=($width-18)
	$top:=46
	$bottom:=($height-40)
	var $plotW; $plotH : Real
	$plotW:=($right-$left)
	$plotH:=($bottom-$top)

	var $svg : Text
	$svg:="<svg xmlns='http://www.w3.org/2000/svg' width='"+String($width)+"' height='"+String($height)
	$svg+="' viewBox='0 0 "+String($width)+" "+String($height)+"'>"
	$svg+="<rect x='0' y='0' width='"+String($width)+"' height='"+String($height)+"' fill='#FFFFFF'/>"

	// ---- horizontal grid + y labels --------------------------------------
	var $i; $n : Integer
	$n:=4
	var $format : Text
	$format:="##0"
	If ($decimals>0)
		$format:="##0."+("0"*$decimals)
	End if 
	For ($i; 0; $n)
		var $gy; $gval : Real
		$gy:=($bottom-(($plotH/$n)*$i))
		$gval:=($min+((($max-$min)/$n)*$i))
		$svg+="<line x1='"+String($left)+"' y1='"+String($gy)+"' x2='"+String($right)+"' y2='"+String($gy)
		$svg+="' stroke='#E6EAEE' stroke-width='1' vector-effect='non-scaling-stroke'/>"
		$svg+="<text x='"+String(($left-8))+"' y='"+String(($gy+4))+"' font-size='10' fill='#7A8794' text-anchor='end'"
		$svg+=" font-family='Helvetica Neue, Hiragino Sans, sans-serif'>"+String($gval; $format)+This.escapeXML($unit)+"</text>"
	End for 

	// ---- x labels --------------------------------------------------------
	var $count : Integer
	$count:=$labels.length
	var $showEvery : Integer
	$showEvery:=1
	If ($count>12)
		$showEvery:=(Int($count/12)+1)
	End if 
	For ($i; 0; $count-1)
		If ((($i%$showEvery)=0) || ($i=($count-1)))
			var $cx : Real
			$cx:=($left+(($plotW*($i+0.5))/$count))
			If ($count>1)
				$cx:=($left+(($plotW*$i)/($count-1)))
			End if 
			$svg+="<text x='"+String($cx)+"' y='"+String(($bottom+16))+"' font-size='10' fill='#7A8794' text-anchor='middle'"
			$svg+=" font-family='Helvetica Neue, Hiragino Sans, sans-serif'>"+This.escapeXML(String($labels[$i]))+"</text>"
		End if 
	End for 

	// ---- axis lines ------------------------------------------------------
	$svg+="<line x1='"+String($left)+"' y1='"+String($top)+"' x2='"+String($left)+"' y2='"+String($bottom)
	$svg+="' stroke='#C4CDD5' stroke-width='1'/>"
	$svg+="<line x1='"+String($left)+"' y1='"+String($bottom)+"' x2='"+String($right)+"' y2='"+String($bottom)
	$svg+="' stroke='#C4CDD5' stroke-width='1'/>"

	// ---- series ----------------------------------------------------------
	var $legendX : Real
	$legendX:=($left-6)
	var $valueCount : Integer
	var $denominator : Integer
	For each ($s; $series)
		var $color : Text
		$color:=String($s.color)
		If ($color="")
			$color:="#2F54E5"
		End if 
		var $values : Collection
		$values:=$s.values
		If ($values=Null)
			$values:=[]
		End if 
		$valueCount:=$values.length
		$denominator:=1
		If ($valueCount>1)
			$denominator:=($valueCount-1)
		End if 

		// dots, and one polyline per contiguous run of values
		var $run : Collection
		$run:=[]
		var $idx : Integer
		For ($idx; 0; $valueCount-1)
			var $val : Variant
			$val:=$values[$idx]
			If (Value type($val)=Is real)
				var $px; $py : Real
				$px:=($left+(($plotW*$idx)/$denominator))
				$py:=($bottom-((($val-$min)/($max-$min))*$plotH))
				$run.push(String($px)+","+String($py))
				$svg+="<circle cx='"+String($px)+"' cy='"+String($py)+"' r='2.5' fill='"+This.escapeXML($color)+"'/>"
			Else 
				$svg:=This.drawLine($svg; $run; $color)
				$run:=[]
			End if 
		End for 
		$svg:=This.drawLine($svg; $run; $color)

		// legend entry
		$svg+="<rect x='"+String($legendX)+"' y='18' width='10' height='10' fill='"+This.escapeXML($color)+"'/>"
		$svg+="<text x='"+String(($legendX+15))+"' y='27' font-size='11' fill='#3C4858'"
		$svg+=" font-family='Helvetica Neue, Hiragino Sans, sans-serif'>"+This.escapeXML(String($s.name))+"</text>"
		$legendX:=($legendX+24+(Length(String($s.name))*9))
	End for each 

	$svg+="</svg>"

	// ---- rasterise -------------------------------------------------------
	var $picture : Picture
	var $xmlRef : Text
	$xmlRef:=DOM Parse XML variable($svg; False)
	If (Length($xmlRef)=0)
		return $picture
	End if 
	SVG EXPORT TO PICTURE($xmlRef; $picture)
	return $picture

Function drawLine($svg : Text; $run : Collection; $color : Text) : Text
	If ($run.length<2)
		return $svg
	End if 
	var $points : Text
	$points:=$run.join(" ")
	var $out : Text
	$out:=$svg+"<polyline points='"+$points+"' fill='none' stroke='"+This.escapeXML($color)+"' stroke-width='2'"
	$out+=" stroke-linejoin='round' stroke-linecap='round'/>"
	return $out

Function escapeXML($text : Text) : Text
	var $out : Text
	$out:=Replace string($text; "&"; "&amp;")
	$out:=Replace string($out; "<"; "&lt;")
	$out:=Replace string($out; ">"; "&gt;")
	$out:=Replace string($out; "'"; "&apos;")
	$out:=Replace string($out; "\""; "&quot;")
	return $out
