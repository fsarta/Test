(* Method: FB_SP_VisionCam.PolicyEngine *)

PolicyEngine := TRUE;

IF NOT m_bInit THEN
    FOR i := SINT#1 TO c_siFeedsMax DO
        iFeed := stCfg.astMap[i].iFeed;
        IF (iFeed >= DINT#1) AND (iFeed <= TO_DINT(c_siFeedsMax)) AND bUseFeedArrays THEN
            stCfg.astMap[i].rLastTrig := arBeltPos[iFeed];
        ELSE
            stCfg.astMap[i].rLastTrig := rBeltPos;
        END_IF
    END_FOR
    m_udiLastInt := udiTickMs;
    m_bExtPrev   := bExtTrig;
    m_bInit      := TRUE;
END_IF

(* 1) Snapshot pre-delay trigger position and service delay timer if armed *)
IF m_bTrigReq AND (NOT m_bHasExtLatch) THEN
    FOR i := SINT#1 TO c_siFeedsMax DO
        IF abLatchValid[i] THEN
            m_arExtLatch[i] := arLatchPos[i];
        ELSIF bUseFeedArrays THEN
            m_arExtLatch[i] := arBeltPos[i];
        ELSE
            m_arExtLatch[i] := rBeltPos;
        END_IF
    END_FOR
    m_bHasExtLatch := TRUE;
END_IF

IF m_bTrigReq AND (stCfg.tDelay > T#0ms) THEN
    m_bDelayRun := TRUE;
    m_fbDelay(IN := TRUE, PT := stCfg.tDelay, Q => m_bDelayDone, ET => );
    IF m_bDelayDone THEN
        THIS.Fire();
    END_IF
    RETURN;
END_IF

IF m_bTrigReq THEN
    THIS.Fire();
    RETURN;
END_IF

(* 2) Evaluate configured trigger mode *)
CASE stCfg.eTrig OF
    ET_SP_TrigMode#Distance:
        bAnyF  := FALSE;
        bMapOk := FALSE;
        FOR i := SINT#1 TO c_siFeedsMax DO
            iFeed := stCfg.astMap[i].iFeed;
            IF (iFeed >= DINT#1) AND (iFeed <= TO_DINT(c_siFeedsMax))
               AND (stCfg.astMap[i].rTrigDist > 0.0) THEN
                bMapOk := TRUE;
                IF abiFeedFree[iFeed] THEN
                    bAnyF := TRUE;
                    IF bUseFeedArrays THEN
                        rPosF := arBeltPos[iFeed];
                        rSpdF := arBeltSpeed[iFeed];
                    ELSE
                        rPosF := rBeltPos;
                        rSpdF := rBeltSpeed;
                    END_IF
                    rEff := stCfg.astMap[i].rTrigDist *
                            CLAMP(
                                ABS(rSpdF) / CLAMP(stCfg.astMap[i].rRefSpeed, 1.0, c_rRealMax),
                                0.5,
                                2.0
                            );
                    rTrav := ABS(rPosF - stCfg.astMap[i].rLastTrig);
                    IF rTrav >= rEff THEN
                        m_bTrigReq := TRUE;
                    END_IF
                END_IF
            END_IF
        END_FOR
        IF bMapOk AND (NOT bAnyF) THEN
            RETURN;
        END_IF

    ET_SP_TrigMode#External:
        IF bExtTrig AND (NOT m_bExtPrev) THEN
            m_bTrigReq := TRUE;
        END_IF
        m_bExtPrev := bExtTrig;

    ET_SP_TrigMode#Interval:
        IF (stCfg.tInterval > T#0ms)
           AND ((udiTickMs - m_udiLastInt) >= TO_UDINT(TO_DINT(stCfg.tInterval))) THEN
            m_bTrigReq := TRUE;
        END_IF

    ELSE
        (* Manual mode triggers exclusively via TriggerNow() *)
END_CASE

IF m_bTrigReq AND (NOT m_bHasExtLatch) THEN
    FOR i := SINT#1 TO c_siFeedsMax DO
        IF abLatchValid[i] THEN
            m_arExtLatch[i] := arLatchPos[i];
        ELSIF bUseFeedArrays THEN
            m_arExtLatch[i] := arBeltPos[i];
        ELSE
            m_arExtLatch[i] := rBeltPos;
        END_IF
    END_FOR
    m_bHasExtLatch := TRUE;
END_IF

IF m_bTrigReq AND (stCfg.tDelay <= T#0ms) THEN
    THIS.Fire();
END_IF
