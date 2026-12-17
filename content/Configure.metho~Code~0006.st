(* Method: FB_SP_ToolCtl.Configure *)

Configure := ET_SP_RetCode#Done;
IF (iRobot < SINT#1) OR (iRobot > c_siRobots) THEN
    Configure := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF

m_iRob   := iRobot;
m_astCfg := astTools;
m_bCfgOk := TRUE;

FOR ch := SINT#1 TO c_siIoChMax DO
    abPickOut[ch]   := FALSE;
    abPickMask[ch]  := FALSE;
    abPlaceOut[ch]  := FALSE;
    abPlaceMask[ch] := FALSE;
END_FOR

FOR t := SINT#1 TO c_siTools DO
    IF m_astCfg[t].bUsed THEN
        uiP := THIS.ChPick(t);
        IF (uiP >= UINT#1) AND (uiP <= c_uiIoChMax) THEN
            abPickMask[uiP] := TRUE;
        END_IF
        uiR := THIS.ChPlace(t);
        IF (uiR >= UINT#1) AND (uiR <= c_uiIoChMax) THEN
            abPlaceMask[uiR] := TRUE;
        END_IF
    END_IF
END_FOR
