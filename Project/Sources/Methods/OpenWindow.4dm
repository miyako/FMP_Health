// Opens a form in its own window, reusing an existing window of the same
// process and title instead of opening a duplicate (hub pattern, 4dstartup).
// All windows of this app share the UI process, like FileMaker's card windows.
//
// $blocking=False: the dialog opens asynchronously and the caller continues
//                  immediately (list forms, hub windows).
// $blocking=True : the caller waits until the dialog is closed (detail forms),
//                  so it can refresh its lists right afterwards.

#DECLARE($formName : Text; $title : Text; $data : Object; $blocking : Boolean)

var $i; $win : Integer

ARRAY LONGINT($windows; 0)
WINDOW LIST($windows)
For ($i; 1; Size of array($windows))
	$win:=$windows{$i}
	If (Window process($win)=Current process) && (Get window title($win)=$title)
		BRING TO FRONT($win)
		return
	End if
End for 

$win:=Open form window($formName; Plain form window; Horizontally centered; Vertically centered)
SET WINDOW TITLE($title; $win)
If ($blocking)
	DIALOG($formName; $data)
Else 
	DIALOG($formName; $data; *)
End if 
