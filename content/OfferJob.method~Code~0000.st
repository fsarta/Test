(* Method: FB_SP_Robot.OfferJob *)

OfferJob := FALSE;
IF (NOT m_bCfgOk) OR m_bFault OR (NOT m_Mot.bEnabled) OR (NOT m_Mot.bHomed) THEN
    RETURN;
END_IF
IF (stJob.uiCount < UINT#1) OR (stJob.uiCount > stCfg.uiMaxGrip)
   OR (stJob.uiCount > TO_UINT(c_siCups)) THEN
    RETURN;
END_IF

IF (NOT m_bJobVld) AND ((m_eSt = ET_SP_RobState#WaitJob) OR (m_eSt = ET_SP_RobState#Ready)) THEN
    m_stJob          := stJob;
    m_bJobVld        := TRUE;
    m_bNextJobVld    := FALSE;
    m_iItem          := SINT#1;
    m_uiRetry        := UINT#0;
    m_bPickNg        := FALSE;
    m_bPlaceNg       := FALSE;
    m_bSync          := (stJob.eExec = ET_SP_GripExec#SyncAll) AND (stJob.uiCount >= UINT#2);
    m_bRegrip        := FALSE;
    m_bEvalArm       := FALSE;
    m_bSyncPlaceRun  := FALSE;
    m_bSyncPlaceDone := FALSE;
    m_bSyncPlaceOk   := FALSE;
    m_bTrkPl         := FALSE;
    m_bTrkReq        := FALSE;
    FOR i := SINT#1 TO c_siCups DO
        m_abCupOk[i]     := FALSE;
        m_auiCupRetry[i] := UINT#0;
    END_FOR
    m_eSt        := ET_SP_RobState#PlanPick;
    stOut.bReady := FALSE;
    stOut.bBusy  := TRUE;
    OfferJob     := TRUE;
ELSIF m_bJobVld AND (NOT m_bNextJobVld) AND (m_eSt <> ET_SP_RobState#Paused) THEN
    m_stNextJob  := stJob;
    m_bNextJobVld := TRUE;
    stOut.bReady := FALSE;
    OfferJob     := TRUE;
END_IF
