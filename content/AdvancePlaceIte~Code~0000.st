(* Method: FB_SP_Robot.AdvancePlaceItem *)

AdvancePlaceItem := FALSE;
IF m_stJob.uiCount < UINT#1 THEN
    RETURN;
END_IF
iMax := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
FOR i := SINT#1 TO iMax DO
    IF m_stJob.astItems[i].bPlace
       AND ((NOT m_stJob.astItems[i].bPick) OR m_stJob.astItems[i].bPicked)
       AND (NOT m_stJob.astItems[i].bPlaced)
       AND (NOT m_stJob.astItems[i].bNg) THEN
        m_iItem          := i;
        AdvancePlaceItem := TRUE;
        EXIT;
    END_IF
END_FOR
