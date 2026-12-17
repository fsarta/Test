(* Method: FB_SP_RobMotion.SimBody *)

SimBody       := TRUE;
bEnabled      := bEnable;
bHomed        := bEnable;
bReadyForNext := FALSE;

IF bStopReq OR (NOT bEnable) THEN
    bBusy        := FALSE;
    m_udiSeqPrev := udiSeq;
    m_rZoneSim   := 0.0;
    m_bTrkSess   := FALSE;
    m_bTrkArm    := FALSE;
    bTrkSess     := FALSE;
    bTrkInSync   := FALSE;
    p2Now        := m_p2Sim;
    rZNow        := m_rZSim;
    RETURN;
END_IF

IF (udiSeq <> m_udiSeqPrev) AND (eMv <> ET_SP_MvKind#None) THEN
    bBusy      := TRUE;
    m_rZoneSim := MAX(rZone, 0.0);
    IF (eMv = ET_SP_MvKind#TrackAbs) AND bTrkReq THEN
        m_bTrkSess := TRUE;
    ELSE
        m_bTrkSess := FALSE;
    END_IF
END_IF
m_udiSeqPrev := udiSeq;

IF bBusy THEN
    rDX   := stTarget[1] - m_p2Sim.X;
    rDY   := stTarget[2] - m_p2Sim.Y;
    rDZ   := stTarget[3] - m_rZSim;
    rD    := SQRT(rDX * rDX + rDY * rDY + rDZ * rDZ);
    rStep := MAX(rVel, 1.0) * m_rDtSec;

    IF rD <= rStep THEN
        m_p2Sim.X  := stTarget[1];
        m_p2Sim.Y  := stTarget[2];
        m_p2Sim.Rz := stTarget[6];
        m_rZSim     := stTarget[3];
        bBusy       := FALSE;
        bDone       := TRUE;
    ELSIF rD > 1.0E-9 THEN
        m_p2Sim.X  := m_p2Sim.X + (rDX / rD) * rStep;
        m_p2Sim.Y  := m_p2Sim.Y + (rDY / rD) * rStep;
        m_rZSim     := m_rZSim + (rDZ / rD) * rStep;
        m_p2Sim.Rz := stTarget[6];
        IF (m_rZoneSim > 0.0) AND ((rD - rStep) <= m_rZoneSim) THEN
            bReadyForNext := TRUE;
        END_IF
    END_IF
END_IF

IF (NOT bTrkReq) AND (NOT bBusy) THEN
    m_bTrkSess := FALSE;
END_IF

p2Now      := m_p2Sim;
rZNow      := m_rZSim;
bTrkSess   := m_bTrkSess;
bTrkInSync := m_bTrkSess AND bBusy;
