(* Method: FB_SP_VisionCam.Fire *)

Fire         := TRUE;
m_bTrigPulse := TRUE;
m_uiTrigHold := UINT#2;
m_bTrigReq   := FALSE;
m_bDelayRun  := FALSE;
m_bDelayDone := FALSE;
m_fbDelay(IN := FALSE, PT := T#0ms, Q => , ET => );

FOR i := SINT#1 TO c_siFeedsMax DO
    IF m_bHasExtLatch THEN
        m_arTrigBeltPos[i] := m_arExtLatch[i];
    ELSIF abLatchValid[i] THEN
        m_arTrigBeltPos[i] := arLatchPos[i];
    ELSIF bUseFeedArrays THEN
        m_arTrigBeltPos[i] := arBeltPos[i];
    ELSE
        m_arTrigBeltPos[i] := rBeltPos;
    END_IF
END_FOR

FOR i := SINT#1 TO c_siFeedsMax DO
    iFeed := stCfg.astMap[i].iFeed;
    IF (iFeed >= DINT#1) AND (iFeed <= TO_DINT(c_siFeedsMax)) THEN
        rPosFeed := m_arTrigBeltPos[iFeed];
    ELSE
        rPosFeed := rBeltPos;
    END_IF
    stCfg.astMap[i].rLastTrig := rPosFeed;
END_FOR

iFeed := stCfg.astMap[1].iFeed;
IF (iFeed >= DINT#1) AND (iFeed <= TO_DINT(c_siFeedsMax)) THEN
    stOut.rLastTrigPos := m_arTrigBeltPos[iFeed];
ELSE
    stOut.rLastTrigPos := rBeltPos;
END_IF

m_bHasExtLatch     := FALSE;
stOut.udiTriggers  := stOut.udiTriggers + UDINT#1;
m_udiLastInt       := udiTickMs;
