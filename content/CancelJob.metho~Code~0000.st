(* Method: FB_SP_Robot.CancelJob *)

CancelJob        := TRUE;
m_bJobVld        := FALSE;
m_bNextJobVld    := FALSE;
m_bRegrip        := FALSE;
m_bSyncPlaceRun  := FALSE;
m_bSyncPlaceDone := FALSE;
m_bTrkPl         := FALSE;
m_bTrkReq        := FALSE;
m_bSegBelt       := FALSE;
nActLim := FUN_SP_ClampI(TO_DINT(stCfg.uiNumAct), DINT#0, TO_DINT(c_uiActMax));
FOR iAct := DINT#1 TO nActLim DO
    stAct := stCfg.astAct[iAct];
    IF stAct.bEnable THEN
        IF (stAct.eKind = ET_SP_ActKind#BoolSet) OR (stAct.eKind = ET_SP_ActKind#BoolReset)
           OR (stAct.eKind = ET_SP_ActKind#BoolToggle) OR (stAct.eKind = ET_SP_ActKind#BoolPulse) THEN
            IF (stAct.uiOutCh >= UINT#1) AND (stAct.uiOutCh <= c_uiAuxDoMax) THEN
                iChAct                    := TO_DINT(stAct.uiOutCh);
                abAuxDoOut[iChAct]        := FALSE;
                m_audiPulseRemMs[iChAct]  := UDINT#0;
            END_IF
        ELSIF (stAct.eKind = ET_SP_ActKind#AnaSet) OR (stAct.eKind = ET_SP_ActKind#AnaRamp)
              OR (stAct.eKind = ET_SP_ActKind#AnaVelProp) THEN
            IF (stAct.uiOutCh >= UINT#1) AND (stAct.uiOutCh <= c_uiAuxAoMax) THEN
                iChAct := TO_DINT(stAct.uiOutCh);
                IF stAct.eSafe = ET_SP_ActSafe#SafeValue THEN
                    arAuxAoOut[iChAct] := stAct.rValB;
                ELSE
                    arAuxAoOut[iChAct] := 0.0;
                END_IF
            END_IF
        END_IF
    END_IF
END_FOR
FOR i := SINT#1 TO c_siCups DO
    m_abCupOk[i]     := FALSE;
    m_auiCupRetry[i] := UINT#0;
END_FOR
m_Tool.AbortAll();
IF (m_eSt <> ET_SP_RobState#Fault) AND (m_eSt <> ET_SP_RobState#Paused) THEN
    m_eSt := ET_SP_RobState#WaitJob;
END_IF
