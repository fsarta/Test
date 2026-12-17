(* Method: FB_SP_Robot.Fsm *)

Fsm := TRUE;
CASE m_eSt OF

    ET_SP_RobState#Init:
        m_uiHomeMs := UDINT#0;
        IF bSysRun OR m_bHomePwr THEN
            m_eSt := ET_SP_RobState#Homing;
        END_IF

    ET_SP_RobState#Homing:
        IF m_bEnter THEN
            m_uiHomeMs := UDINT#0;
        ELSE
            m_uiHomeMs := m_uiHomeMs + uiDtMs;
        END_IF
        IF m_Mot.bHomed THEN
            m_eSt := ET_SP_RobState#Ready;
        ELSE
            diHomeLim := TO_DINT(stCfg.tHomeTimeout);
            IF (diHomeLim > DINT#0) AND (m_uiHomeMs > TO_UDINT(diHomeLim)) THEN
                THIS.EnterFault(UINT#4);
            END_IF
        END_IF

    ET_SP_RobState#Ready:
        m_eSt := ET_SP_RobState#WaitJob;

    ET_SP_RobState#WaitJob:
        IF (NOT m_Mot.bEnabled) AND (NOT m_bJobVld) THEN
            m_eSt := ET_SP_RobState#Init;
        ELSIF m_bCmdHome AND (NOT m_bJobVld) THEN
            m_eSt := ET_SP_RobState#Homing;
        ELSIF m_bJobVld THEN
            m_eSt := ET_SP_RobState#PlanPick;
        END_IF

    (* ------------------------------ PICK --------------------------------- *)
    ET_SP_RobState#PlanPick:
        IF NOT m_bJobVld THEN
            m_eSt := ET_SP_RobState#WaitJob;
        ELSIF m_bSync AND THIS.SyncPickPending() THEN
            THIS.CompSyncPickTargets();
            m_bPicking := TRUE;
            m_eSt      := ET_SP_RobState#MoveApp;
        ELSIF THIS.AdvancePickItem() THEN
            THIS.CompPickTargets();
            m_bPicking := TRUE;
            m_eSt      := ET_SP_RobState#MoveApp;
        ELSE
            m_eSt := ET_SP_RobState#PlanPlace;
        END_IF

    ET_SP_RobState#MoveApp:
        IF m_bEnter THEN
            stJI    := m_stJob.astItems[m_iItem];
            m_iTool := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiTool), DINT#1, TO_DINT(c_siTools)));
            IF m_bTrkReq THEN
                THIS.MvToBelt(m_stApp, m_stAppBelt, stCfg.rVelApp, stCfg.ePrecApp);
            ELSE
                THIS.MvTo(m_stApp, ET_SP_MvKind#DirectAbs, stCfg.rVelApp, stCfg.ePrecApp);
            END_IF
        ELSIF m_Mot.bDone OR m_Mot.bReadyForNext THEN
            m_eSt := ET_SP_RobState#TrackPick;
        END_IF

    ET_SP_RobState#TrackPick:
        IF m_bEnter THEN
            THIS.MvToBelt(m_stPt, m_stPtBelt, stCfg.rVelTrack, stCfg.ePrecPick);
        ELSIF m_Mot.bDone THEN
            m_uiToolTo := UDINT#0;
            m_eSt      := ET_SP_RobState#Grip;
        END_IF

    ET_SP_RobState#Grip:
        IF m_bEnter THEN
            IF m_bSync AND (NOT m_bRegrip) THEN
                bOk := (m_Tool.GripSync(m_iTool, m_stJob.uiCount) = ET_SP_RetCode#Done);
            ELSE
                bOk := (m_Tool.GripStart(m_iTool) = ET_SP_RetCode#Done);
            END_IF
            IF NOT bOk THEN
                THIS.EnterFault(UINT#2);
            END_IF
        ELSE
            m_uiToolTo := m_uiToolTo + uiDtMs;
            IF m_Tool.bDone THEN
                IF m_bSync AND (NOT m_bRegrip) THEN
                    m_bEvalArm := TRUE;
                    m_eSt      := ET_SP_RobState#GripEval;
                ELSIF m_bRegrip THEN
                    stJI      := m_stJob.astItems[m_iItem];
                    iCupS     := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiCup), DINT#1, TO_DINT(c_siCups)));
                    m_bRegrip := FALSE;
                    IF (NOT stCfg.bVerifyPick) OR m_bDryRun OR THIS.CupHolding(iCupS) THEN
                        m_stJob.astItems[m_iItem].bPicked := TRUE;
                        m_abCupOk[m_iItem]                := TRUE;
                    END_IF
                    m_eSt := ET_SP_RobState#GripEval;
                ELSE
                    stJI  := m_stJob.astItems[m_iItem];
                    iCupS := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiCup), DINT#1, TO_DINT(c_siCups)));
                    IF stCfg.bVerifyPick AND (NOT m_bDryRun) AND (NOT THIS.CupHolding(iCupS)) THEN
                        m_uiRetry := m_uiRetry + UINT#1;
                        IF m_uiRetry <= stCfg.uiRetries THEN
                            m_eSt := ET_SP_RobState#TrackPick;
                        ELSE
                            m_stJob.astItems[m_iItem].bNg := TRUE;
                            m_bPickNg                     := TRUE;
                            m_uiRetry                     := UINT#0;
                            m_eSt                         := ET_SP_RobState#Depart;
                        END_IF
                    ELSE
                        m_stJob.astItems[m_iItem].bPicked := TRUE;
                        m_uiRetry                         := UINT#0;
                        m_eSt                             := ET_SP_RobState#Depart;
                    END_IF
                END_IF
            ELSE
                diToolLim := TO_DINT(stCfg.astTools[m_iTool].tGrip);
                IF diToolLim < DINT#0 THEN
                    diToolLim := DINT#0;
                END_IF
                IF m_uiToolTo > (TO_UDINT(diToolLim) + UDINT#2000) THEN
                    THIS.EnterFault(UINT#2);
                END_IF
            END_IF
        END_IF

    ET_SP_RobState#GripEval:
        iMax := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
        IF m_bEnter AND m_bEvalArm THEN
            m_bEvalArm := FALSE;
            FOR i := SINT#1 TO iMax DO
                iCupS := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.astItems[i].uiCup), DINT#1, TO_DINT(c_siCups)));
                IF stCfg.bVerifyPick AND (NOT m_bDryRun) THEN
                    m_abCupOk[i] := m_Tool.astStat[m_iTool].abCupFbk[iCupS];
                ELSE
                    m_abCupOk[i] := TRUE;
                END_IF
                IF m_abCupOk[i] THEN
                    m_stJob.astItems[i].bPicked := TRUE;
                END_IF
            END_FOR
        END_IF

        bOk := FALSE;
        FOR i := SINT#1 TO iMax DO
            IF m_stJob.astItems[i].bPick
               AND (NOT m_abCupOk[i]) AND (NOT m_stJob.astItems[i].bNg) THEN
                IF m_auiCupRetry[i] < stCfg.uiRetries THEN
                    m_auiCupRetry[i] := m_auiCupRetry[i] + UINT#1;
                    m_iItem          := i;
                    m_bRegrip        := TRUE;
                    THIS.CompPickTargets();
                    m_eSt := ET_SP_RobState#TrackPick;
                    bOk   := TRUE;
                    EXIT;
                ELSE
                    m_stJob.astItems[i].bNg := TRUE;
                    m_bPickNg               := TRUE;
                END_IF
            END_IF
        END_FOR
        IF NOT bOk THEN
            m_eSt := ET_SP_RobState#Depart;
        END_IF

    ET_SP_RobState#Depart:
        IF m_bEnter THEN
            THIS.MvToBelt(m_stDep, m_stDepBelt, stCfg.rVelApp, stCfg.ePrecApp);
        ELSIF m_Mot.bDone
              OR (m_Mot.bReadyForNext
                  AND ((NOT m_Mot.bTrkSess) OR (ABS(m_stDep[3] - m_Mot.rZNow) <= m_rZone))) THEN
            m_eSt := ET_SP_RobState#PlanPick;
        END_IF

    (* ------------------------------ PLACE -------------------------------- *)
    ET_SP_RobState#PlanPlace:
        IF NOT m_bJobVld THEN
            m_eSt := ET_SP_RobState#WaitJob;
        ELSIF THIS.SyncPlaceTry() THEN
            m_bPicking := FALSE;
            m_eSt      := ET_SP_RobState#MovePlace;
        ELSIF THIS.AdvancePlaceItem() THEN
            THIS.CompPlaceTargets();
            m_bPicking := FALSE;
            m_eSt      := ET_SP_RobState#MovePlace;
        ELSIF stCfg.bDeferVerify AND (NOT m_bDryRun) THEN
            m_eSt := ET_SP_RobState#Verify;
        ELSE
            THIS.CloseJob();
        END_IF

    ET_SP_RobState#MovePlace:
        IF m_bEnter THEN
            stJI    := m_stJob.astItems[m_iItem];
            m_iTool := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiTool), DINT#1, TO_DINT(c_siTools)));
            IF m_bTrkPl THEN
                THIS.MvToBelt(m_stApp, m_stAppBelt, stCfg.rVelApp, stCfg.ePrecApp);
            ELSE
                THIS.MvTo(m_stApp, ET_SP_MvKind#DirectAbs, stCfg.rVelApp, stCfg.ePrecApp);
            END_IF
        ELSIF m_Mot.bDone OR m_Mot.bReadyForNext THEN
            m_eSt := ET_SP_RobState#Place;
        END_IF

    ET_SP_RobState#Place:
        IF m_bEnter THEN
            IF m_bTrkPl THEN
                THIS.MvToBelt(m_stPt, m_stPtBelt, stCfg.rVelPlace, stCfg.ePrecPlace);
            ELSE
                THIS.MvTo(m_stPt, ET_SP_MvKind#LinearAbs, stCfg.rVelPlace, stCfg.ePrecPlace);
            END_IF
        ELSIF m_Mot.bDone THEN
            m_uiToolTo := UDINT#0;
            m_eSt      := ET_SP_RobState#Release;
        END_IF

    ET_SP_RobState#Release:
        IF m_bEnter THEN
            bOk := (m_Tool.PlaceStart(m_iTool) = ET_SP_RetCode#Done);
            IF NOT bOk THEN
                THIS.EnterFault(UINT#3);
            END_IF
        ELSE
            m_uiToolTo := m_uiToolTo + uiDtMs;
            IF m_Tool.bDone THEN
                IF m_bSyncPlaceRun THEN
                    m_bSyncPlaceRun  := FALSE;
                    m_bSyncPlaceDone := TRUE;
                    iMax := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
                    FOR i := SINT#1 TO iMax DO
                        stJI := m_stJob.astItems[i];
                        IF stJI.bPlace AND ((NOT stJI.bPick) OR stJI.bPicked)
                           AND (NOT stJI.bPlaced) AND (NOT stJI.bNg) THEN
                            iCupS := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiCup), DINT#1, TO_DINT(c_siCups)));
                            IF (NOT stCfg.bVerifyPlace) OR m_bDryRun OR (NOT THIS.CupHolding(iCupS)) THEN
                                m_stJob.astItems[i].bPlaced := TRUE;
                            END_IF
                        END_IF
                    END_FOR
                    i := THIS.FirstFailedPlace();
                    IF i > SINT#0 THEN
                        m_auiCupRetry[i] := m_auiCupRetry[i] + UINT#1;
                        m_iItem          := i;
                        THIS.CompPlaceTargets();
                        m_eSt := ET_SP_RobState#Place;
                    ELSE
                        m_eSt := ET_SP_RobState#Retreat;
                    END_IF
                ELSE
                    stJI  := m_stJob.astItems[m_iItem];
                    iCupS := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiCup), DINT#1, TO_DINT(c_siCups)));
                    IF stCfg.bVerifyPlace AND (NOT m_bDryRun) AND THIS.CupHolding(iCupS) THEN
                        m_uiRetry := m_uiRetry + UINT#1;
                        IF m_uiRetry <= stCfg.uiRetries THEN
                            m_eSt := ET_SP_RobState#Place;
                        ELSE
                            m_stJob.astItems[m_iItem].bNg := TRUE;
                            m_bPlaceNg                    := TRUE;
                            m_uiRetry                     := UINT#0;
                            m_eSt                         := ET_SP_RobState#Retreat;
                        END_IF
                    ELSE
                        m_stJob.astItems[m_iItem].bPlaced := TRUE;
                        m_uiRetry                         := UINT#0;
                        m_eSt                             := ET_SP_RobState#Retreat;
                    END_IF
                END_IF
            ELSE
                diToolLim := TO_DINT(stCfg.astTools[m_iTool].tRelease);
                IF diToolLim < DINT#0 THEN
                    diToolLim := DINT#0;
                END_IF
                IF m_uiToolTo > (TO_UDINT(diToolLim) + UDINT#2000) THEN
                    THIS.EnterFault(UINT#3);
                END_IF
            END_IF
        END_IF

    ET_SP_RobState#Retreat:
        IF m_bEnter THEN
            IF m_bTrkPl THEN
                THIS.MvToBelt(m_stDep, m_stDepBelt, stCfg.rVelApp, stCfg.ePrecApp);
            ELSE
                THIS.MvTo(m_stDep, ET_SP_MvKind#LinearAbs, stCfg.rVelApp, stCfg.ePrecApp);
            END_IF
        ELSIF m_Mot.bDone
              OR (m_Mot.bReadyForNext
                  AND ((NOT m_Mot.bTrkSess) OR (ABS(m_stDep[3] - m_Mot.rZNow) <= m_rZone))) THEN
            m_eSt := ET_SP_RobState#PlanPlace;
        END_IF

    (* ---------------------------- VERIFY --------------------------------- *)
    ET_SP_RobState#Verify:
        (* Deferred post-cycle audit: verify vacuum dropped on placed cups and
           persists on pick-only cups before closing the job. *)
        iMax := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
        FOR i := SINT#1 TO iMax DO
            stJI    := m_stJob.astItems[i];
            m_iTool := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiTool), DINT#1, TO_DINT(c_siTools)));
            iCupS   := TO_SINT(FUN_SP_ClampI(TO_DINT(stJI.uiCup), DINT#1, TO_DINT(c_siCups)));
            IF NOT stJI.bNg THEN
                IF stJI.bPlace AND stJI.bPlaced THEN
                    IF THIS.CupHolding(iCupS) THEN
                        m_stJob.astItems[i].bPlaced   := FALSE;
                        m_stJob.astItems[i].bNg       := TRUE;
                        m_bPlaceNg                    := TRUE;
                    ELSE
                        m_stJob.astItems[i].bVerified := TRUE;
                    END_IF
                ELSIF stJI.bPick AND stJI.bPicked AND (NOT stJI.bPlace) THEN
                    IF NOT THIS.CupHolding(iCupS) THEN
                        m_stJob.astItems[i].bPicked   := FALSE;
                        m_stJob.astItems[i].bNg       := TRUE;
                        m_bPickNg                     := TRUE;
                    ELSE
                        m_stJob.astItems[i].bVerified := TRUE;
                    END_IF
                END_IF
            END_IF
        END_FOR
        THIS.CloseJob();

    (* -------------------------- SUPERVISORY ------------------------------ *)
    ET_SP_RobState#Paused:
        (* Frozen in place; resume / zone release handled in FB body *)

    ET_SP_RobState#Fault:
        IF m_bCmdReset THEN
            THIS.ClearFault();
        END_IF

    ELSE
        m_eSt := ET_SP_RobState#WaitJob;
END_CASE
