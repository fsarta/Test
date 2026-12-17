(* Method: FB_SP_Robot.CloseJob *)

CloseJob   := TRUE;
m_stJobRes := m_stJob;
bJobDone   := TRUE;
m_uiCycles := m_uiCycles + UDINT#1;
m_bTrkPl   := FALSE;
m_bTrkReq  := FALSE;

IF m_bNextJobVld THEN
    m_stJob          := m_stNextJob;
    m_bNextJobVld    := FALSE;
    m_bJobVld        := TRUE;
    m_iItem          := SINT#1;
    m_uiRetry        := UINT#0;
    m_bPickNg        := FALSE;
    m_bPlaceNg       := FALSE;
    m_bSync          := (m_stJob.eExec = ET_SP_GripExec#SyncAll) AND (m_stJob.uiCount >= UINT#2);
    m_bRegrip        := FALSE;
    m_bEvalArm       := FALSE;
    m_bSyncPlaceRun  := FALSE;
    m_bSyncPlaceDone := FALSE;
    m_bSyncPlaceOk   := FALSE;
    FOR i := SINT#1 TO c_siCups DO
        m_abCupOk[i]     := FALSE;
        m_auiCupRetry[i] := UINT#0;
    END_FOR
    m_eSt := ET_SP_RobState#PlanPick;
ELSE
    m_bJobVld        := FALSE;
    m_bSync          := FALSE;
    m_bRegrip        := FALSE;
    m_bSyncPlaceRun  := FALSE;
    m_bSyncPlaceDone := FALSE;
    m_bSyncPlaceOk   := FALSE;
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
    IF m_Mot.bTrkSess THEN
        stHold[1] := m_Mot.p2Now.X;
        stHold[2] := m_Mot.p2Now.Y;
        stHold[3] := m_Mot.rZNow;
        stHold[4] := m_Mot.p2Now.Rx;
        stHold[5] := m_Mot.p2Now.Ry;
        stHold[6] := m_Mot.p2Now.Rz;
        THIS.MvTo(stHold, ET_SP_MvKind#DirectAbs, stCfg.rVelApp, stCfg.ePrecApp);
    END_IF
    m_eSt := ET_SP_RobState#WaitJob;
END_IF
