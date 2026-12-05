//%attributes = {"invisible":true}
// Error handler used by the test harness: reports the first error on stderr.
var $first : Object
ON ERR CALL(""; ek local)
$first:=Last errors[0]
LOG EVENT(Into system standard outputs; "failed in "+Error method+":"+String(Error line)+" ("+String($first.errCode)+"): "+$first.message)
