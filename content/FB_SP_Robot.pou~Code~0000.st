(* POU: FB_SP_Robot *)

bJobDone := FALSE;

(* 0) Configuration gate --------------------------------------------------- *)
IF NOT m_bCfgOk THEN
    stOut.eState := ET_SP_RobState#Init;
    RETURN;
END_IF

(* 1) Command latch & manual homing power latch ---------------------------- *)
THIS.LatchCmds();
IF m_bCmdHome THEN
    m_bHomePwr := TRUE;
ELSIF m_bCmdStop OR m_bFault OR (m_bSysRunPrev AND (NOT bSysRun)) THEN
    m_bHomePwr := FALSE;
END_IF
m_bSysRunPrev := bSysRun;

(* 2) Pause / resume / collision zone hold BEFORE motion adapter ----------- *)
IF (NOT bZoneOk) AND (m_eSt <> ET_SP_RobState#Paused)
   AND (m_eSt <> ET_SP_RobState#Fault) AND (m_eSt <> ET_SP_RobState#Init)
   AND (m_eSt <> ET_SP_RobState#Homing) AND (m_eSt <> ET_SP_RobState#Ready)
   AND (m_eSt <> ET_SP_RobState#WaitJob) THEN
    m_bZoneHold := TRUE;
    m_eStPaused := m_eSt;
    m_eSt       := ET_SP_RobState#Paused;
ELSIF m_bZoneHold AND bZoneOk AND (m_eSt = ET_SP_RobState#Paused) THEN
    m_bZoneHold := FALSE;
    m_eSt       := m_eStPaused;
    m_eStPrev   := ET_SP_RobState#Paused; (* Force m_bEnter = TRUE to re-arm move *)
ELSIF m_bPauseReq AND (m_eSt <> ET_SP_RobState#Paused)
      AND (m_eSt <> ET_SP_RobState#Fault) THEN
    m_bZoneHold := FALSE;
    m_eStPaused := m_eSt;
    m_eSt       := ET_SP_RobState#Paused;
ELSIF m_bResumeReq AND (m_eSt = ET_SP_RobState#Paused) AND (NOT m_bZoneHold) THEN
    m_eSt     := m_eStPaused;
    m_eStPrev := ET_SP_RobState#Paused; (* Force m_bEnter = TRUE to re-arm move *)
END_IF

(* 3) Update belt encoder axis index when idle or arming a new pick/place feed *)
IF (NOT m_Mot.bTrkSess)
   OR (m_eSt = ET_SP_RobState#PlanPick)
   OR (m_eSt = ET_SP_RobState#PlanPlace)
   OR (m_eSt = ET_SP_RobState#MoveApp)
   OR (m_eSt = ET_SP_RobState#MovePlace) THEN
    m_iTrkBelt := FUN_SP_ClampI(m_iFeedNow, DINT#1, TO_DINT(c_siFeeds));
END_IF

(* 4) Subordinate FB bodies (VAR_IN_OUT bound exclusively here) ------------ *)
m_Mot(
    bSim          := bSim,
    bEnable       := (bSysRun OR m_bHomePwr) AND (NOT m_bFault),
    bStopReq      := m_bCmdStop OR (m_eSt = ET_SP_RobState#Paused) OR m_bFault,
    bReset        := m_bCmdReset,
    uiDtMs        := uiDtMs,
    udiSeq        := m_udiMvSeq,
    eMv           := m_eMv,
    stTarget      := m_stTarget,
    rVel          := m_rVel * CLAMP(rVelScale, 0.1, 1.0),
    rAcc          := stCfg.rAcc,
    rDec          := stCfg.rDec,
    rZone         := m_rZone,
    rBeltSpd      := 0.0,
    stTargetBelt  := m_stTargetBelt,
    stBeltOrg     := m_stBeltOrg,
    stObjBelt     := m_stObjBelt,
    rEncCap       := m_rEncCap,
    rSyncDist     := m_rSyncDist,
    bTrkReq       := m_bTrkReq,
    iFwStatMode   := stFw.g_eFwStatMode,
    bFwReadyIn    := bFwReady,
    bFwRefIn      := bFwRef,
    ioGrp         := ioGrp,
    ioBelt        := ioaBelt[m_iTrkBelt],
    bEnabled      => ,
    bHomed        => ,
    bBusy         => ,
    bDone         => ,
    bReadyForNext => ,
    bErr          => ,
    uiErrId       => ,
    p2Now         => ,
    rZNow         => ,
    bTrkSess      => ,
    bTrkInSync    =>
);

m_Tool(
    bInhibit    := m_bDryRun,
    bVerifyPick := stCfg.bVerifyPick,
    uiDtMs      := uiDtMs,
    abToolFbkIn := abToolFbkIn,
    astStat     => ,
    bAnyBusy    => ,
    bDone       => ,
    abPickOut   => abPickOut,
    abPickMask  => abPickMask,
    abPlaceOut  => abPlaceOut,
    abPlaceMask => abPlaceMask
);

(* 5) Motion adapter fault propagation ------------------------------------- *)
IF m_Mot.bErr AND (m_eSt <> ET_SP_RobState#Fault) THEN
    IF m_Mot.uiErrId > UINT#0 THEN
        THIS.EnterFault(m_Mot.uiErrId);
    ELSE
        THIS.EnterFault(UINT#1);
    END_IF
END_IF

(* 6) Main FSM with exact state-entry edge detection ----------------------- *)
eStBefore := m_eSt;
m_bEnter  := (m_eSt <> m_eStPrev);
m_eStPrev := eStBefore;
THIS.Fsm();

(* 7) Publish status telemetry --------------------------------------------- *)
THIS.Publish();
