(* Method: FB_SP_ToolCtl.CaptureCups *)

CaptureCups := TRUE;
IF (m_iTool < SINT#1) OR (m_iTool > c_siTools) THEN
    RETURN;
END_IF

uiOk := UINT#0;
FOR i := SINT#1 TO c_siCups DO
    IF i <= TO_SINT(FUN_SP_ClampI(TO_DINT(m_uiSyncCups), DINT#1, TO_DINT(c_siCups))) THEN
        astStat[m_iTool].abCupFbk[i] := m_bInhibit OR THIS.FbkCup(m_iTool, i);
    ELSE
        astStat[m_iTool].abCupFbk[i] := FALSE;
    END_IF
    IF astStat[m_iTool].abCupFbk[i] THEN
        uiOk := uiOk + UINT#1;
    END_IF
END_FOR
astStat[m_iTool].uiCupOk := uiOk;
