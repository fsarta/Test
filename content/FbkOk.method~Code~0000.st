(* Method: FB_SP_ToolCtl.FbkOk *)

FbkOk := FALSE;
uiCh  := THIS.ChFbk(iTool);
IF (uiCh >= UINT#1) AND (uiCh <= c_uiIoChMax) THEN
    FbkOk := abToolFbkIn[uiCh];
END_IF
