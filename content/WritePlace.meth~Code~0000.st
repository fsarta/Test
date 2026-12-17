(* Method: FB_SP_ToolCtl.WritePlace *)

WritePlace := FALSE;
uiCh       := THIS.ChPlace(iTool);
IF (uiCh < UINT#1) OR (uiCh > c_uiIoChMax) THEN
    RETURN;
END_IF

abPlaceMask[uiCh] := TRUE;
IF m_bInhibit THEN
    abPlaceOut[uiCh] := FALSE;
    RETURN;
END_IF
abPlaceOut[uiCh] := bOn;
WritePlace       := TRUE;
