(* POU: FB_SP_ToolCtl *)

bDone      := FALSE;
m_bInhibit := bInhibit;

IF m_bInhibit THEN
    (* Guarantee all owned physical outputs drop immediately if dry-run toggles ON *)
    IF (m_iTool >= SINT#1) AND (m_iTool <= c_siTools) THEN
        THIS.WritePick(m_iTool, FALSE);
        THIS.WritePlace(m_iTool, FALSE);
    END_IF
END_IF

IF (m_eOp > SINT#0) AND (m_iTool >= SINT#1) AND (m_iTool <= c_siTools) THEN
    m_uiT := m_uiT + uiDtMs;

    IF m_eOp = SINT#1 THEN
        astStat[m_iTool].bGripping := TRUE;
        IF m_uiT >= m_uiDur THEN
            m_eOp                      := SINT#0;
            bDone                      := TRUE;
            astStat[m_iTool].bGripping := FALSE;
            astStat[m_iTool].bHolding  := bInhibit OR (NOT bVerifyPick) OR THIS.FbkOk(m_iTool);
            astStat[m_iTool].udiPicks  := astStat[m_iTool].udiPicks + UDINT#1;
            IF m_bSync THEN
                THIS.CaptureCups();
                m_bSync := FALSE;
            END_IF
        END_IF
    ELSIF m_eOp = SINT#2 THEN
        IF m_uiT >= m_uiDur THEN
            THIS.WritePlace(m_iTool, FALSE);
            m_eOp                      := SINT#0;
            bDone                      := TRUE;
            astStat[m_iTool].bHolding  := FALSE;
            astStat[m_iTool].udiPlaces := astStat[m_iTool].udiPlaces + UDINT#1;
        END_IF
    END_IF
END_IF

THIS.RefreshFbk();
bAnyBusy := (m_eOp > SINT#0);
