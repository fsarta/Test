(* POU: FB_SP_RobMotion *)

bDone         := FALSE;
bErr          := FALSE;
bReadyForNext := FALSE;
IF uiDtMs > UDINT#0 THEN
    m_rDtSec := UDINT_TO_LREAL(uiDtMs) / 1000.0;
ELSE
    m_rDtSec := 0.002;
END_IF

IF bSim THEN
    THIS.SimBody();
    RETURN;
END_IF

(* 1) Group enable and status resolution (serviced every scan) ------------- *)
m_fbEn(
    AxesGroup := ioGrp,
    Execute   := bEnable,
    Done      => ,
    Busy      => ,
    Error     => ,
    ErrorID   =>
);
IF iFwStatMode = SINT#1 THEN
    bEnabled := bFwReadyIn;
    bHomed   := bFwRefIn;
ELSE
    bEnabled := bEnable;
    bHomed   := bEnabled;
END_IF

(* 2) Controlled group stop & fault reset (called EVERY scan for edges) ---- *)
IF bStopReq THEN
    m_bLinExecA := FALSE;
    m_bLinExecB := FALSE;
    m_bDirExecA := FALSE;
    m_bDirExecB := FALSE;
    m_bSupA     := FALSE;
    m_bSupB     := FALSE;
    m_bMvReArm  := FALSE;
    m_bTrkArm    := FALSE;
    m_bTrkDrop   := FALSE;
    m_bTrkReSync := FALSE;
    IF m_bTrkSess OR m_bTrkExec THEN
        m_bTrkSess := FALSE;
        m_bTrkExec := FALSE;
        m_bTrkRel  := TRUE;
    END_IF
    m_fbTrkTo(IN := FALSE, PT := T#2S);
    m_udiSeqPrev := udiSeq;
    bBusy        := FALSE;
END_IF

m_fbStop(
    AxesGroup    := ioGrp,
    Execute      := bStopReq,
    Deceleration := MAX(rDec, 100.0),
    Done         => ,
    Busy         => ,
    Error        => ,
    ErrorID      =>
);

m_fbRst(
    AxesGroup := ioGrp,
    Execute   := bReset,
    Done      => ,
    Busy      => ,
    Error     => ,
    ErrorID   =>
);

(* 3) Live MCS TCP actual position reader ---------------------------------- *)
m_fbPos(
    AxesGroup   := ioGrp,
    Enable      := bEnabled,
    CoordSystem := MC_CoordinateSystem#MCS,
    Valid       => m_bPosValid,
    Busy        => ,
    Error       => ,
    ErrorID     => ,
    Position    => m_arrActPos
);
IF m_bPosValid THEN
    p2Now.X  := m_arrActPos[1];
    p2Now.Y  := m_arrActPos[2];
    p2Now.Rz := m_arrActPos[6];
    rZNow     := m_arrActPos[3];
END_IF

(* 4) Sequence edge detection & Ping-Pong bank arming (when not stopped) --- *)
IF NOT bStopReq THEN
    IF m_bMvReArm THEN
        m_bMvReArm := FALSE;
        IF m_iBank = SINT#1 THEN
            IF m_bPendDir THEN
                m_bDirExecA := TRUE;
            ELSE
                m_bLinExecA := TRUE;
            END_IF
        ELSE
            IF m_bPendDir THEN
                m_bDirExecB := TRUE;
            ELSE
                m_bLinExecB := TRUE;
            END_IF
        END_IF
    ELSIF (udiSeq <> m_udiSeqPrev) AND (eMv <> ET_SP_MvKind#None) THEN
        m_udiSeqPrev := udiSeq;
        m_bNewPcs    := (eMv = ET_SP_MvKind#TrackAbs) AND bTrkReq;
        m_bNewDir    := (eMv = ET_SP_MvKind#DirectAbs) AND (NOT m_bNewPcs);

        IF m_iBank = SINT#1 THEN
            m_bPrevBusy := (m_bLinExecA AND m_bLinBusyA AND (NOT m_bLinDoneA) AND (NOT m_bLinErrA) AND (NOT m_bLinAbortA))
                           OR (m_bDirExecA AND m_bDirBusyA AND (NOT m_bDirDoneA) AND (NOT m_bDirErrA) AND (NOT m_bDirAbortA));
            m_bPrevPcs  := (m_eCsA = MC_CoordinateSystem#PCS);
            m_rPrevZone := m_rZoneA;
            m_bAltIdle  := (NOT m_bLinExecB) AND (NOT m_bDirExecB) AND (NOT m_bLinBusyB) AND (NOT m_bDirBusyB);
        ELSE
            m_bPrevBusy := (m_bLinExecB AND m_bLinBusyB AND (NOT m_bLinDoneB) AND (NOT m_bLinErrB) AND (NOT m_bLinAbortB))
                           OR (m_bDirExecB AND m_bDirBusyB AND (NOT m_bDirDoneB) AND (NOT m_bDirErrB) AND (NOT m_bDirAbortB));
            m_bPrevPcs  := (m_eCsB = MC_CoordinateSystem#PCS);
            m_rPrevZone := m_rZoneB;
            m_bAltIdle  := (NOT m_bLinExecA) AND (NOT m_bDirExecA) AND (NOT m_bLinBusyA) AND (NOT m_bDirBusyA);
        END_IF

        IF m_bNewPcs THEN
            (* PCS conveyor-synchronized linear move *)
            m_bTrkDrop := FALSE;
            m_bAnchorChg := m_bTrkSess AND (
                (ABS(rEncCap - m_rRecPos) > 0.001)
                OR (ABS(stObjBelt.X - m_arrObjIni[1]) > 0.001)
                OR (ABS(stObjBelt.Y - m_arrObjIni[2]) > 0.001)
                OR (ABS(stBeltOrg.X - m_arrCbOrg[1]) > 0.001)
                OR (ABS(stBeltOrg.Y - m_arrCbOrg[2]) > 0.001)
                OR (ABS(stBeltOrg.Rz - m_arrCbOrg[6]) > 0.001)
            );
            IF (NOT m_bTrkSess) OR m_bAnchorChg THEN
                m_bLinExecA    := FALSE;
                m_bLinExecB    := FALSE;
                m_bDirExecA    := FALSE;
                m_bDirExecB    := FALSE;
                m_bSupA        := FALSE;
                m_bSupB        := FALSE;
                m_arrCbOrg[1]  := stBeltOrg.X;
                m_arrCbOrg[2]  := stBeltOrg.Y;
                m_arrCbOrg[3]  := stBeltOrg.Z;
                m_arrCbOrg[4]  := 0.0;
                m_arrCbOrg[5]  := 0.0;
                m_arrCbOrg[6]  := stBeltOrg.Rz;
                m_arrObjIni[1] := stObjBelt.X;
                m_arrObjIni[2] := stObjBelt.Y;
                m_arrObjIni[3] := stObjBelt.Z;
                m_arrObjIni[4] := 0.0;
                m_arrObjIni[5] := 0.0;
                m_arrObjIni[6] := stObjBelt.Rz;
                m_rRecPos      := rEncCap;
                m_stTrkOpt.SyncIn.ConveyorDistance := MAX(rSyncDist, 1.0);
                IF m_bAnchorChg THEN
                    m_bTrkExec   := FALSE;
                    m_bTrkReSync := TRUE;
                ELSE
                    m_bTrkExec   := TRUE;
                    m_bTrkReSync := FALSE;
                END_IF
                m_bTrkSess := TRUE;
                m_bTrkRel  := FALSE;
                m_bTrkArm  := TRUE;
                m_fbTrkTo(IN := FALSE, PT := T#2S);
                m_bCanBlend := FALSE;
            ELSE
                m_bCanBlend := m_bPrevBusy AND m_bPrevPcs AND (m_rPrevZone > 0.0) AND m_bAltIdle AND m_bTrkActi;
                IF NOT m_bCanBlend THEN
                    IF m_iBank = SINT#1 THEN
                        m_bLinExecA := FALSE;
                        m_bDirExecA := FALSE;
                        m_bSupA     := FALSE;
                    ELSE
                        m_bLinExecB := FALSE;
                        m_bDirExecB := FALSE;
                        m_bSupB     := FALSE;
                    END_IF
                ELSE
                    IF m_iBank = SINT#1 THEN
                        m_bSupA := TRUE;
                    ELSE
                        m_bSupB := TRUE;
                    END_IF
                END_IF
                m_bTrkArm := (NOT m_bTrkActi);
            END_IF

            IF m_iBank = SINT#1 THEN
                m_iBank        := SINT#2;
                m_arrPosB      := stTargetBelt;
                m_rVelB        := MAX(rVel, 1.0);
                m_rAccB        := MAX(rAcc, 100.0);
                m_rDecB        := MAX(rDec, 100.0);
                m_eCsB         := MC_CoordinateSystem#PCS;
                m_rZoneB       := MAX(rZone, 0.0);
                m_bSupB        := FALSE;
                m_bDirExecB    := FALSE;
                IF m_bCanBlend THEN
                    m_eBufB        := MC_BufferMode#BlendingPrevious;
                    m_eTmB         := MC_TransitionMode#TMCornerDistance;
                    m_arrTransB[1] := m_rPrevZone;
                ELSE
                    m_eBufB        := MC_BufferMode#Aborting;
                    m_eTmB         := MC_TransitionMode#TMNone;
                    m_arrTransB[1] := 0.0;
                END_IF
                IF NOT m_bTrkArm THEN
                    IF m_bAltIdle THEN
                        m_bLinExecB := TRUE;
                    ELSE
                        m_bLinExecB := FALSE;
                        m_bPendDir  := FALSE;
                        m_bMvReArm  := TRUE;
                    END_IF
                ELSE
                    m_bLinExecB := FALSE;
                END_IF
            ELSE
                m_iBank        := SINT#1;
                m_arrPosA      := stTargetBelt;
                m_rVelA        := MAX(rVel, 1.0);
                m_rAccA        := MAX(rAcc, 100.0);
                m_rDecA        := MAX(rDec, 100.0);
                m_eCsA         := MC_CoordinateSystem#PCS;
                m_rZoneA       := MAX(rZone, 0.0);
                m_bSupA        := FALSE;
                m_bDirExecA    := FALSE;
                IF m_bCanBlend THEN
                    m_eBufA        := MC_BufferMode#BlendingPrevious;
                    m_eTmA         := MC_TransitionMode#TMCornerDistance;
                    m_arrTransA[1] := m_rPrevZone;
                ELSE
                    m_eBufA        := MC_BufferMode#Aborting;
                    m_eTmA         := MC_TransitionMode#TMNone;
                    m_arrTransA[1] := 0.0;
                END_IF
                IF NOT m_bTrkArm THEN
                    IF m_bAltIdle THEN
                        m_bLinExecA := TRUE;
                    ELSE
                        m_bLinExecA := FALSE;
                        m_bPendDir  := FALSE;
                        m_bMvReArm  := TRUE;
                    END_IF
                ELSE
                    m_bLinExecA := FALSE;
                END_IF
            END_IF
        ELSE
            (* Static MCS move (LinearAbs, DirectAbs, or non-tracked TrackAbs) *)
            m_bTrkArm := FALSE;
            IF m_bTrkSess THEN
                m_bTrkDrop := TRUE;
            END_IF

            m_bCanBlend := m_bPrevBusy AND (NOT m_bPrevPcs) AND (m_rPrevZone > 0.0) AND m_bAltIdle;
            IF m_bCanBlend THEN
                IF m_iBank = SINT#1 THEN
                    m_bSupA := TRUE;
                ELSE
                    m_bSupB := TRUE;
                END_IF
            ELSE
                IF m_iBank = SINT#1 THEN
                    m_bLinExecA := FALSE;
                    m_bDirExecA := FALSE;
                    m_bSupA     := FALSE;
                ELSE
                    m_bLinExecB := FALSE;
                    m_bDirExecB := FALSE;
                    m_bSupB     := FALSE;
                END_IF
            END_IF

            IF m_iBank = SINT#1 THEN
                m_iBank   := SINT#2;
                m_arrPosB := stTarget;
                m_rVelB   := MAX(rVel, 1.0);
                m_rAccB   := MAX(rAcc, 100.0);
                m_rDecB   := MAX(rDec, 100.0);
                m_eCsB    := MC_CoordinateSystem#MCS;
                m_rZoneB  := MAX(rZone, 0.0);
                m_bSupB   := FALSE;
                IF m_bCanBlend THEN
                    m_eBufB        := MC_BufferMode#BlendingPrevious;
                    m_eTmB         := MC_TransitionMode#TMCornerDistance;
                    m_arrTransB[1] := m_rPrevZone;
                ELSE
                    m_eBufB        := MC_BufferMode#Aborting;
                    m_eTmB         := MC_TransitionMode#TMNone;
                    m_arrTransB[1] := 0.0;
                END_IF
                IF m_bAltIdle THEN
                    m_bDirExecB := m_bNewDir;
                    m_bLinExecB := (NOT m_bNewDir);
                ELSE
                    m_bDirExecB := FALSE;
                    m_bLinExecB := FALSE;
                    m_bPendDir  := m_bNewDir;
                    m_bMvReArm  := TRUE;
                END_IF
            ELSE
                m_iBank   := SINT#1;
                m_arrPosA := stTarget;
                m_rVelA   := MAX(rVel, 1.0);
                m_rAccA   := MAX(rAcc, 100.0);
                m_rDecA   := MAX(rDec, 100.0);
                m_eCsA    := MC_CoordinateSystem#MCS;
                m_rZoneA  := MAX(rZone, 0.0);
                m_bSupA   := FALSE;
                IF m_bCanBlend THEN
                    m_eBufA        := MC_BufferMode#BlendingPrevious;
                    m_eTmA         := MC_TransitionMode#TMCornerDistance;
                    m_arrTransA[1] := m_rPrevZone;
                ELSE
                    m_eBufA        := MC_BufferMode#Aborting;
                    m_eTmA         := MC_TransitionMode#TMNone;
                    m_arrTransA[1] := 0.0;
                END_IF
                IF m_bAltIdle THEN
                    m_bDirExecA := m_bNewDir;
                    m_bLinExecA := (NOT m_bNewDir);
                ELSE
                    m_bDirExecA := FALSE;
                    m_bLinExecA := FALSE;
                    m_bPendDir  := m_bNewDir;
                    m_bMvReArm  := TRUE;
                END_IF
            END_IF
        END_IF
    ELSE
        m_udiSeqPrev := udiSeq;
        IF (m_iBank = SINT#1) AND (m_bLinExecA OR m_bDirExecA) THEN
            m_rVelA := MAX(rVel, 1.0);
        ELSIF (m_iBank = SINT#2) AND (m_bLinExecB OR m_bDirExecB) THEN
            m_rVelB := MAX(rVel, 1.0);
        END_IF
    END_IF
END_IF

(* 5) Native conveyor belt tracking session & 2 s sync watchdog ------------ *)
m_fbTrk(
    AxesGroup             := ioGrp,
    ConveyorBelt          := ioBelt,
    Execute               := m_bTrkExec AND (NOT bStopReq),
    ConveyorBeltOrigin    := m_arrCbOrg,
    InitialObjectPosition := m_arrObjIni,
    RecordedPosition      := m_rRecPos,
    ExecutionMode         := MC_ExecutionMode#Immediately,
    TrackOptions          := m_stTrkOpt,
    Done                  => ,
    Busy                  => m_bTrkBusy,
    Active                => m_bTrkActi,
    CommandAborted        => m_bTrkAbort,
    Error                 => m_bTrkErr,
    ErrorID               => m_uiTrkErr
);

IF NOT bStopReq THEN
    IF m_bTrkErr AND m_bTrkSess THEN
        bErr         := TRUE;
        uiErrId      := UINT#201;
        m_bTrkArm    := FALSE;
        m_bTrkReSync := FALSE;
        m_bLinExecA  := FALSE;
        m_bLinExecB  := FALSE;
        m_bDirExecA  := FALSE;
        m_bDirExecB  := FALSE;
        m_bMvReArm   := FALSE;
        m_bTrkSess   := FALSE;
        m_bTrkExec   := FALSE;
        m_bTrkRel    := FALSE;
        m_fbTrkTo(IN := FALSE, PT := T#2S);
    ELSIF m_bTrkSess AND (NOT m_bTrkActi) AND m_bTrkArm THEN
        m_fbTrkTo(IN := TRUE, PT := T#2S);
        IF m_fbTrkTo.Q THEN
            bErr         := TRUE;
            uiErrId      := UINT#202;
            m_bTrkArm    := FALSE;
            m_bTrkReSync := FALSE;
            m_bTrkSess   := FALSE;
            m_bTrkExec   := FALSE;
            m_bTrkRel    := FALSE;
            m_fbTrkTo(IN := FALSE, PT := T#2S);
        END_IF
    ELSE
        m_fbTrkTo(IN := FALSE, PT := T#2S);
    END_IF

    IF m_bTrkReSync THEN
        m_bTrkReSync := FALSE;
        m_bTrkExec   := TRUE;
    ELSIF m_bTrkArm AND m_bTrkActi THEN
        m_bTrkArm := FALSE;
        IF m_iBank = SINT#1 THEN
            m_bLinExecA := TRUE;
        ELSE
            m_bLinExecB := TRUE;
        END_IF
    END_IF
END_IF

(* 6) Unconditional every-scan Ping-Pong motion FB servicing --------------- *)
m_fbLinA(
    AxesGroup           := ioGrp,
    Execute             := m_bLinExecA,
    Position            := m_arrPosA,
    Velocity            := m_rVelA,
    Acceleration        := m_rAccA,
    Deceleration        := m_rDecA,
    CoordSystem         := m_eCsA,
    BufferMode          := m_eBufA,
    TransitionMode      := m_eTmA,
    TransitionParameter := m_arrTransA,
    Done                => m_bLinDoneA,
    Busy                => m_bLinBusyA,
    Active              => m_bLinActA,
    CommandAborted      => m_bLinAbortA,
    Error               => m_bLinErrA,
    ErrorID             => m_uiLinErrA
);

m_fbLinB(
    AxesGroup           := ioGrp,
    Execute             := m_bLinExecB,
    Position            := m_arrPosB,
    Velocity            := m_rVelB,
    Acceleration        := m_rAccB,
    Deceleration        := m_rDecB,
    CoordSystem         := m_eCsB,
    BufferMode          := m_eBufB,
    TransitionMode      := m_eTmB,
    TransitionParameter := m_arrTransB,
    Done                => m_bLinDoneB,
    Busy                => m_bLinBusyB,
    Active              => m_bLinActB,
    CommandAborted      => m_bLinAbortB,
    Error               => m_bLinErrB,
    ErrorID             => m_uiLinErrB
);

m_fbDirA(
    AxesGroup           := ioGrp,
    Execute             := m_bDirExecA,
    Position            := m_arrPosA,
    LimitVelocity       := m_rVelA,
    LimitAccel          := m_rAccA,
    LimitDecel          := m_rDecA,
    CoordSystem         := m_eCsA,
    BufferMode          := m_eBufA,
    TransitionMode      := m_eTmA,
    TransitionParameter := m_arrTransA,
    Done                => m_bDirDoneA,
    Busy                => m_bDirBusyA,
    Active              => m_bDirActA,
    CommandAborted      => m_bDirAbortA,
    Error               => m_bDirErrA,
    ErrorID             => m_uiDirErrA
);

m_fbDirB(
    AxesGroup           := ioGrp,
    Execute             := m_bDirExecB,
    Position            := m_arrPosB,
    LimitVelocity       := m_rVelB,
    LimitAccel          := m_rAccB,
    LimitDecel          := m_rDecB,
    CoordSystem         := m_eCsB,
    BufferMode          := m_eBufB,
    TransitionMode      := m_eTmB,
    TransitionParameter := m_arrTransB,
    Done                => m_bDirDoneB,
    Busy                => m_bDirBusyB,
    Active              => m_bDirActB,
    CommandAborted      => m_bDirAbortB,
    Error               => m_bDirErrB,
    ErrorID             => m_uiDirErrB
);

(* 7) Background bank retirement & foreground status / bReadyForNext ------- *)
IF NOT bStopReq THEN
    (* Snapshot whether alternate bank ALREADY saw Execute = FALSE at Step 6 *)
    IF m_iBank = SINT#1 THEN
        m_bAltIdle := (NOT m_bLinExecB) AND (NOT m_bDirExecB) AND (NOT m_bLinBusyB) AND (NOT m_bDirBusyB);
    ELSE
        m_bAltIdle := (NOT m_bLinExecA) AND (NOT m_bDirExecA) AND (NOT m_bLinBusyA) AND (NOT m_bDirBusyA);
    END_IF

    (* Retire Bank A when superseded by Bank B *)
    IF m_bSupA THEN
        IF m_bLinExecA AND m_bLinErrA THEN
            bErr        := TRUE;
            uiErrId     := m_uiLinErrA;
            m_bLinExecA := FALSE;
            m_bSupA     := FALSE;
        ELSIF m_bDirExecA AND m_bDirErrA THEN
            bErr        := TRUE;
            uiErrId     := m_uiDirErrA;
            m_bDirExecA := FALSE;
            m_bSupA     := FALSE;
        ELSIF (m_bLinExecA AND (m_bLinDoneA OR m_bLinAbortA OR (NOT m_bLinBusyA)))
              OR (m_bDirExecA AND (m_bDirDoneA OR m_bDirAbortA OR (NOT m_bDirBusyA)))
              OR ((NOT m_bLinExecA) AND (NOT m_bDirExecA)) THEN
            m_bLinExecA := FALSE;
            m_bDirExecA := FALSE;
            m_bSupA     := FALSE;
        END_IF
    END_IF

    (* Retire Bank B when superseded by Bank A *)
    IF m_bSupB THEN
        IF m_bLinExecB AND m_bLinErrB THEN
            bErr        := TRUE;
            uiErrId     := m_uiLinErrB;
            m_bLinExecB := FALSE;
            m_bSupB     := FALSE;
        ELSIF m_bDirExecB AND m_bDirErrB THEN
            bErr        := TRUE;
            uiErrId     := m_uiDirErrB;
            m_bDirExecB := FALSE;
            m_bSupB     := FALSE;
        ELSIF (m_bLinExecB AND (m_bLinDoneB OR m_bLinAbortB OR (NOT m_bLinBusyB)))
              OR (m_bDirExecB AND (m_bDirDoneB OR m_bDirAbortB OR (NOT m_bDirBusyB)))
              OR ((NOT m_bLinExecB) AND (NOT m_bDirExecB)) THEN
            m_bLinExecB := FALSE;
            m_bDirExecB := FALSE;
            m_bSupB     := FALSE;
        END_IF
    END_IF

    (* Extract foreground bank signals *)
    IF m_iBank = SINT#1 THEN
        m_rFgZone := m_rZoneA;
        IF m_bDirExecA THEN
            m_bFgExec  := TRUE;
            m_bFgDone  := m_bDirDoneA;
            m_bFgAct   := m_bDirActA;
            m_bFgAbort := m_bDirAbortA;
            m_bFgErr   := m_bDirErrA;
            m_uiFgErr  := m_uiDirErrA;
        ELSIF m_bLinExecA THEN
            m_bFgExec  := TRUE;
            m_bFgDone  := m_bLinDoneA;
            m_bFgAct   := m_bLinActA;
            m_bFgAbort := m_bLinAbortA;
            m_bFgErr   := m_bLinErrA;
            m_uiFgErr  := m_uiLinErrA;
        ELSE
            m_bFgExec  := FALSE;
            m_bFgDone  := FALSE;
            m_bFgAct   := FALSE;
            m_bFgAbort := FALSE;
            m_bFgErr   := FALSE;
            m_uiFgErr  := UINT#0;
        END_IF
    ELSE
        m_rFgZone := m_rZoneB;
        IF m_bDirExecB THEN
            m_bFgExec  := TRUE;
            m_bFgDone  := m_bDirDoneB;
            m_bFgAct   := m_bDirActB;
            m_bFgAbort := m_bDirAbortB;
            m_bFgErr   := m_bDirErrB;
            m_uiFgErr  := m_uiDirErrB;
        ELSIF m_bLinExecB THEN
            m_bFgExec  := TRUE;
            m_bFgDone  := m_bLinDoneB;
            m_bFgAct   := m_bLinActB;
            m_bFgAbort := m_bLinAbortB;
            m_bFgErr   := m_bLinErrB;
            m_uiFgErr  := m_uiLinErrB;
        ELSE
            m_bFgExec  := FALSE;
            m_bFgDone  := FALSE;
            m_bFgAct   := FALSE;
            m_bFgAbort := FALSE;
            m_bFgErr   := FALSE;
            m_uiFgErr  := UINT#0;
        END_IF
    END_IF

    IF m_bFgExec OR m_bMvReArm OR m_bTrkArm THEN
        bBusy := TRUE;
        IF m_bFgExec AND (m_bFgErr OR m_bFgAbort) THEN
            bErr    := TRUE;
            uiErrId := m_uiFgErr;
            IF m_iBank = SINT#1 THEN
                m_bLinExecA := FALSE;
                m_bDirExecA := FALSE;
            ELSE
                m_bLinExecB := FALSE;
                m_bDirExecB := FALSE;
            END_IF
            bBusy := FALSE;
            IF m_bTrkDrop THEN
                m_bTrkDrop := FALSE;
                m_bTrkSess := FALSE;
                m_bTrkExec := FALSE;
                m_bTrkRel  := TRUE;
            END_IF
        ELSIF m_bFgExec AND m_bFgDone THEN
            bDone := TRUE;
            IF m_iBank = SINT#1 THEN
                m_bLinExecA := FALSE;
                m_bDirExecA := FALSE;
                IF NOT m_bPosValid THEN
                    p2Now.X  := m_arrPosA[1];
                    p2Now.Y  := m_arrPosA[2];
                    p2Now.Rz := m_arrPosA[6];
                    rZNow     := m_arrPosA[3];
                END_IF
            ELSE
                m_bLinExecB := FALSE;
                m_bDirExecB := FALSE;
                IF NOT m_bPosValid THEN
                    p2Now.X  := m_arrPosB[1];
                    p2Now.Y  := m_arrPosB[2];
                    p2Now.Rz := m_arrPosB[6];
                    rZNow     := m_arrPosB[3];
                END_IF
            END_IF
            bBusy := FALSE;
            IF m_bTrkDrop THEN
                m_bTrkDrop := FALSE;
                m_bTrkSess := FALSE;
                m_bTrkExec := FALSE;
                m_bTrkRel  := TRUE;
            END_IF
        ELSE
            bReadyForNext := (NOT bErr) AND m_bFgExec AND m_bFgAct
                             AND (m_rFgZone > 0.0) AND m_bAltIdle
                             AND (NOT m_bTrkArm) AND (NOT m_bMvReArm);
        END_IF
    ELSE
        bBusy := FALSE;
    END_IF

    (* Close tracking session when MCS move aborts MC_TrackConveyorBelt or job ends *)
    IF m_bTrkDrop AND (m_bTrkAbort OR ((NOT m_bTrkActi) AND (NOT m_bTrkBusy))) THEN
        m_bTrkDrop := FALSE;
        m_bTrkSess := FALSE;
        m_bTrkExec := FALSE;
        m_bTrkRel  := m_bTrkBusy;
    ELSIF (NOT bTrkReq) AND (NOT bBusy) AND m_bTrkSess THEN
        m_bTrkDrop := FALSE;
        m_bTrkSess := FALSE;
        m_bTrkExec := FALSE;
        m_bTrkRel  := m_bTrkBusy;
    END_IF
END_IF

(* 8) Session release bookkeeping ------------------------------------------ *)
IF m_bTrkRel AND (NOT m_bTrkActi) AND (NOT m_bTrkBusy) THEN
    m_bTrkRel := FALSE;
END_IF
bTrkSess   := m_bTrkSess OR m_bTrkRel;
bTrkInSync := m_bTrkActi AND (NOT m_bTrkErr) AND (NOT bStopReq);
