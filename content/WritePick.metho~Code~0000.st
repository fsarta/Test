(* Method: FB_SP_ToolCtl.WritePick *)

WritePick := FALSE;
uiCh      := THIS.ChPick(iTool);
IF (uiCh < UINT#1) OR (uiCh > c_uiIoChMax) THEN
    RETURN;
END_IF

abPickMask[uiCh] := TRUE;
IF m_bInhibit THEN
    abPickOut[uiCh] := FALSE;
    RETURN;
END_IF
abPickOut[uiCh] := bOn;
WritePick       := TRUE;
