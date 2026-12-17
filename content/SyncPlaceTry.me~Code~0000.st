(* Method: FB_SP_Robot.SyncPlaceTry *)

SyncPlaceTry := FALSE;
IF (NOT m_bSync) OR m_bSyncPlaceRun OR m_bSyncPlaceDone OR (m_stJob.uiCount < UINT#2) THEN
    RETURN;
END_IF

iMax := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
FOR i := SINT#1 TO iMax DO
    IF m_stJob.astItems[i].bPick
       AND (NOT m_stJob.astItems[i].bPicked)
       AND (NOT m_stJob.astItems[i].bNg) THEN
        RETURN;
    END_IF
END_FOR

uiN := UINT#0;
FOR i := SINT#1 TO iMax DO
    IF m_stJob.astItems[i].bPlace
       AND ((NOT m_stJob.astItems[i].bPick) OR m_stJob.astItems[i].bPicked)
       AND (NOT m_stJob.astItems[i].bPlaced)
       AND (NOT m_stJob.astItems[i].bNg) THEN
        uiN := uiN + UINT#1;
    END_IF
END_FOR
IF uiN < UINT#2 THEN
    RETURN;
END_IF

THIS.CompSyncPlaceTargets();
IF NOT m_bSyncPlaceOk THEN
    m_bSyncPlaceDone := TRUE;
    RETURN;
END_IF

FOR k := SINT#1 TO c_siCups DO
    m_auiCupRetry[k] := UINT#0;
END_FOR
m_bSyncPlaceRun := TRUE;
SyncPlaceTry    := TRUE;
