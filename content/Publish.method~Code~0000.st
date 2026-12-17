(* Method: FB_SP_Robot.Publish *)

Publish        := TRUE;
stOut.eState   := m_eSt;
stOut.bOnline  := m_Mot.bEnabled AND m_Mot.bHomed AND (NOT m_bFault);
stOut.bReady   := stOut.bOnline AND (NOT m_bNextJobVld)
                  AND (((m_eSt = ET_SP_RobState#WaitJob) AND (NOT m_bJobVld))
                       OR (m_bJobVld AND ((m_eSt = ET_SP_RobState#MovePlace)
                                          OR (m_eSt = ET_SP_RobState#Place)
                                          OR (m_eSt = ET_SP_RobState#Release)
                                          OR (m_eSt = ET_SP_RobState#Retreat))));
stOut.bBusy    := m_Mot.bBusy OR m_bJobVld OR ((m_eSt <> ET_SP_RobState#WaitJob)
                  AND (m_eSt <> ET_SP_RobState#Ready)
                  AND (m_eSt <> ET_SP_RobState#Init)
                  AND (m_eSt <> ET_SP_RobState#Fault));
stOut.bFault   := m_bFault;
stOut.bPaused  := (m_eSt = ET_SP_RobState#Paused);
stOut.bDryRun  := m_bDryRun;
stOut.uiCurTool := TO_UINT(FUN_SP_ClampI(TO_DINT(m_iTool), DINT#1, TO_DINT(c_siTools)));

stOut.uiCurFeed      := DINT#0;
stOut.uiCurPlaceFeed := UINT#0;
stOut.uiJobCnt       := UINT#0;
IF m_bJobVld AND (m_stJob.uiCount >= UINT#1) THEN
    stOut.uiJobCnt := m_stJob.uiCount;
    iMax           := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
    IF (m_iItem >= SINT#1) AND (m_iItem <= iMax) THEN
        IF m_stJob.astItems[m_iItem].bPick AND (NOT m_stJob.astItems[m_iItem].bPicked) THEN
            stOut.uiCurFeed := TO_DINT(m_stJob.astItems[m_iItem].iFeedPick);
        END_IF
    END_IF
    FOR i := SINT#1 TO iMax DO
        IF (stOut.uiCurFeed = DINT#0) AND m_stJob.astItems[i].bPick
           AND (NOT m_stJob.astItems[i].bPicked) AND (NOT m_stJob.astItems[i].bNg) THEN
            stOut.uiCurFeed := TO_DINT(m_stJob.astItems[i].iFeedPick);
        END_IF
        IF m_stJob.astItems[i].bPlace AND (NOT m_stJob.astItems[i].bPlaced)
           AND (NOT m_stJob.astItems[i].bNg) AND (m_stJob.astItems[i].iFeedPlace >= SINT#1) THEN
            stOut.uiCurPlaceFeed := TO_UINT(TO_DINT(m_stJob.astItems[i].iFeedPlace));
            EXIT;
        END_IF
    END_FOR
END_IF

(* Convert live MCS TCP position from motion adapter into WCS for HMI and Collision *)
stOut.p2Now.X  := stCfg.stBase.X + ROT_2D_X(stCfg.stBase.Rz, m_Mot.p2Now.X, m_Mot.p2Now.Y);
stOut.p2Now.Y  := stCfg.stBase.Y + ROT_2D_Y(stCfg.stBase.Rz, m_Mot.p2Now.X, m_Mot.p2Now.Y);
stOut.p2Now.Rz := NORM_ANGLE_180(stCfg.stBase.Rz + m_Mot.p2Now.Rz);
stOut.udiCycles := m_uiCycles;
stOut.udiPicks  := UDINT#0;
stOut.udiPlaces := UDINT#0;
uiMask          := UINT#0;
bHold           := FALSE;
FOR i := SINT#1 TO c_siTools DO
    IF stCfg.astTools[i].bUsed THEN
        stOut.udiPicks  := stOut.udiPicks + m_Tool.astStat[i].udiPicks;
        stOut.udiPlaces := stOut.udiPlaces + m_Tool.astStat[i].udiPlaces;
        IF (NOT m_Tool.astStat[i].bHolding)
           OR (m_bJobVld AND (NOT m_bNextJobVld) AND (m_stJob.eKind <> ET_SP_JobKind#Pick)
               AND ((m_eSt = ET_SP_RobState#MovePlace) OR (m_eSt = ET_SP_RobState#Place)
                    OR (m_eSt = ET_SP_RobState#Release) OR (m_eSt = ET_SP_RobState#Retreat))) THEN
            uiMask := TO_UINT(TO_WORD(uiMask) OR SHL(WORD#1, TO_INT(i - SINT#1)));
        END_IF
    END_IF
    IF m_Tool.astStat[i].bHolding THEN
        bHold := TRUE;
    END_IF
END_FOR

stOut.rLoadPct := 0.2;
IF stOut.bBusy THEN
    stOut.rLoadPct := 0.8;
END_IF
stOut.uiErrId    := m_uiErrId;
stOut.bTrkPlace  := m_bTrkPl;
stOut.uiToolMask := uiMask;
stOut.bHolding   := bHold;
