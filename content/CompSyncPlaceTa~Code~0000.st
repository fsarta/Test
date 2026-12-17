(* Method: FB_SP_Robot.CompSyncPlaceTargets *)

CompSyncPlaceTargets := TRUE;
m_bSyncPlaceOk       := FALSE;
IF m_stJob.uiCount < UINT#2 THEN
    RETURN;
END_IF

uiN    := UINT#0;
uiTool := UINT#1;
iMax   := TO_SINT(FUN_SP_ClampI(TO_DINT(m_stJob.uiCount), DINT#1, TO_DINT(c_siCups)));
FOR i := SINT#1 TO iMax DO
    stJI := m_stJob.astItems[i];
    IF stJI.bPlace AND ((NOT stJI.bPick) OR stJI.bPicked)
       AND (NOT stJI.bPlaced) AND (NOT stJI.bNg) THEN
        uiN       := uiN + UINT#1;
        astP[uiN] := stJI.p3Place;
        IF uiN = UINT#1 THEN
            uiTool  := stJI.uiTool;
            m_iItem := i;
        END_IF
        IF (stJI.uiTool >= UINT#1) AND (stJI.uiTool <= TO_UINT(c_siTools))
           AND (stJI.uiCup >= UINT#1) AND (stJI.uiCup <= TO_UINT(c_siCups)) THEN
            astCw[uiN] := stCfg.astTools[stJI.uiTool].astCups[stJI.uiCup];
        ELSE
            astCw[uiN].X  := 0.0;
            astCw[uiN].Y  := 0.0;
            astCw[uiN].Z  := 0.0;
            astCw[uiN].Rx := 0.0;
            astCw[uiN].Ry := 0.0;
            astCw[uiN].Rz := 0.0;
        END_IF
    END_IF
END_FOR
IF uiN < UINT#2 THEN
    RETURN;
END_IF
IF (uiTool < UINT#1) OR (uiTool > TO_UINT(c_siTools)) THEN
    RETURN;
END_IF

rTol     := stCfg.astTools[uiTool].rMatchTol;
rTiltTol := stCfg.astTools[uiTool].rTiltTol;
IF rTol <= 0.0 THEN
    RETURN;
END_IF
IF rTiltTol > 0.0 THEN
    FOR i := SINT#2 TO TO_SINT(uiN) DO
        IF (ABS(ANG_DIFF(astP[1].Rx, astP[i].Rx)) > rTiltTol)
           OR (ABS(ANG_DIFF(astP[1].Ry, astP[i].Ry)) > rTiltTol) THEN
            RETURN;
        END_IF
    END_FOR
END_IF

rYaw   := FUN_SP_FitYaw(astP, uiN, c_siCups);
rRxAcc := 0.0;
rRyAcc := 0.0;
FOR i := SINT#2 TO TO_SINT(uiN) DO
    rRxAcc := rRxAcc + ANG_DIFF(astP[1].Rx, astP[i].Rx);
    rRyAcc := rRyAcc + ANG_DIFF(astP[1].Ry, astP[i].Ry);
END_FOR
rMeanRx := NORM_ANGLE_180(astP[1].Rx + rRxAcc / TO_LREAL(TO_UDINT(uiN)));
rMeanRy := NORM_ANGLE_180(astP[1].Ry + rRyAcc / TO_LREAL(TO_UDINT(uiN)));

rSx := SIN(DEG_TO_RAD(rMeanRx));
rCx := COS(DEG_TO_RAD(rMeanRx));
rSy := SIN(DEG_TO_RAD(rMeanRy));
rCy := COS(DEG_TO_RAD(rMeanRy));
rSz := SIN(DEG_TO_RAD(rYaw));
rCz := COS(DEG_TO_RAD(rYaw));

rTx := 0.0;
rTy := 0.0;
rTz := 0.0;
FOR i := SINT#1 TO TO_SINT(uiN) DO
    rX1   := astCw[i].X;
    rY1   := rCx * astCw[i].Y - rSx * astCw[i].Z;
    rZ1   := rSx * astCw[i].Y + rCx * astCw[i].Z;
    rX2   := rCy * rX1 + rSy * rZ1;
    rCupZ := -rSy * rX1 + rCy * rZ1;
    rCupX := rCz * rX2 - rSz * rY1;
    rCupY := rSz * rX2 + rCz * rY1;
    rTx   := rTx + astP[i].X - rCupX;
    rTy   := rTy + astP[i].Y - rCupY;
    rTz   := rTz + astP[i].Z - rCupZ;
END_FOR
rTx := rTx / TO_LREAL(TO_UDINT(uiN));
rTy := rTy / TO_LREAL(TO_UDINT(uiN));
rTz := rTz / TO_LREAL(TO_UDINT(uiN));

stT.X  := rTx;
stT.Y  := rTy;
stT.Z  := rTz;
stT.Rx := rMeanRx;
stT.Ry := rMeanRy;
stT.Rz := rYaw;

rRes := FUN_SP_ClusterResidual(astP, astCw, stT, uiN, c_siCups);
IF rRes > rTol THEN
    RETURN;
END_IF

m_bSyncPlaceOk := TRUE;
THIS.LoadOff(TO_DINT(m_stJob.astItems[m_iItem].iFeedPlace),
             m_stJob.astItems[m_iItem].stItem.uiTypeId);

rLift := m_stOff.rPtDz;
IF m_bDryRun THEN
    rLift := rLift + stCfg.rZSafe;
END_IF

m_stPt[1] := stT.X;
m_stPt[2] := stT.Y;
m_stPt[3] := stT.Z + rLift;

p11 := rCz * rCy;
p12 := rCz * rSy * rSx - rSz * rCx;
p13 := rCz * rSy * rCx + rSz * rSx;
p21 := rSz * rCy;
p22 := rSz * rSy * rSx + rCz * rCx;
p23 := rSz * rSy * rCx - rCz * rSx;
p31 := -rSy;
p32 := rCy * rSx;
p33 := rCy * rCx;

IF (ABS(m_stOff.rPtDrx) <= 1.0E-6) AND (ABS(m_stOff.rPtDry) <= 1.0E-6) AND (ABS(m_stOff.rPtDrz) <= 1.0E-6) THEN
    m_stPt[4] := rMeanRx;
    m_stPt[5] := rMeanRy;
    m_stPt[6] := rYaw;
ELSE
    rSx := SIN(DEG_TO_RAD(m_stOff.rPtDrx));
    rCx := COS(DEG_TO_RAD(m_stOff.rPtDrx));
    rSy := SIN(DEG_TO_RAD(m_stOff.rPtDry));
    rCy := COS(DEG_TO_RAD(m_stOff.rPtDry));
    rSz := SIN(DEG_TO_RAD(m_stOff.rPtDrz));
    rCz := COS(DEG_TO_RAD(m_stOff.rPtDrz));
    d11 := rCz * rCy;
    d12 := rCz * rSy * rSx - rSz * rCx;
    d13 := rCz * rSy * rCx + rSz * rSx;
    d21 := rSz * rCy;
    d22 := rSz * rSy * rSx + rCz * rCx;
    d23 := rSz * rSy * rCx - rCz * rSx;
    d31 := -rSy;
    d32 := rCy * rSx;
    d33 := rCy * rCx;
    m11 := p11 * d11 + p12 * d21 + p13 * d31;
    m12 := p11 * d12 + p12 * d22 + p13 * d32;
    m21 := p21 * d11 + p22 * d21 + p23 * d31;
    m22 := p21 * d12 + p22 * d22 + p23 * d32;
    m31 := p31 * d11 + p32 * d21 + p33 * d31;
    m32 := p31 * d12 + p32 * d22 + p33 * d32;
    m33 := p31 * d13 + p32 * d23 + p33 * d33;
    p13 := p11 * d13 + p12 * d23 + p13 * d33;
    p23 := p21 * d13 + p22 * d23 + p23 * d33;
    p11 := m11;
    p12 := m12;
    p21 := m21;
    p22 := m22;
    p31 := m31;
    p32 := m32;
    p33 := m33;
    rSy2 := CLAMP(-p31, -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
    m_stPt[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
    IF rCosY2 > 1.0E-6 THEN
        m_stPt[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(p32, p33, 0)));
        m_stPt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(p21, p11, 0)));
    ELSE
        m_stPt[4] := 0.0;
        m_stPt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-p12, p22, 0)));
    END_IF
END_IF

IF m_stOff.bAppToolFrame THEN
    m_stApp[1] := m_stPt[1] + p11 * m_stOff.rAppDx + p12 * m_stOff.rAppDy + p13 * m_stOff.rAppDz;
    m_stApp[2] := m_stPt[2] + p21 * m_stOff.rAppDx + p22 * m_stOff.rAppDy + p23 * m_stOff.rAppDz;
    m_stApp[3] := m_stPt[3] + p31 * m_stOff.rAppDx + p32 * m_stOff.rAppDy + p33 * m_stOff.rAppDz;
    m_stDep[1] := m_stPt[1] + p11 * m_stOff.rDepDx + p12 * m_stOff.rDepDy + p13 * m_stOff.rDepDz;
    m_stDep[2] := m_stPt[2] + p21 * m_stOff.rDepDx + p22 * m_stOff.rDepDy + p23 * m_stOff.rDepDz;
    m_stDep[3] := m_stPt[3] + p31 * m_stOff.rDepDx + p32 * m_stOff.rDepDy + p33 * m_stOff.rDepDz;
ELSE
    m_stApp[1] := m_stPt[1] + m_stOff.rAppDx;
    m_stApp[2] := m_stPt[2] + m_stOff.rAppDy;
    m_stApp[3] := m_stPt[3] + ABS(m_stOff.rAppDz);
    m_stDep[1] := m_stPt[1] + m_stOff.rDepDx;
    m_stDep[2] := m_stPt[2] + m_stOff.rDepDy;
    m_stDep[3] := m_stPt[3] + ABS(m_stOff.rDepDz);
END_IF

IF (ABS(m_stOff.rAppDrx) <= 1.0E-6) AND (ABS(m_stOff.rAppDry) <= 1.0E-6) AND (ABS(m_stOff.rAppDrz) <= 1.0E-6) THEN
    m_stApp[4] := m_stPt[4];
    m_stApp[5] := m_stPt[5];
    m_stApp[6] := m_stPt[6];
ELSE
    rSx := SIN(DEG_TO_RAD(m_stOff.rAppDrx));
    rCx := COS(DEG_TO_RAD(m_stOff.rAppDrx));
    rSy := SIN(DEG_TO_RAD(m_stOff.rAppDry));
    rCy := COS(DEG_TO_RAD(m_stOff.rAppDry));
    rSz := SIN(DEG_TO_RAD(m_stOff.rAppDrz));
    rCz := COS(DEG_TO_RAD(m_stOff.rAppDrz));
    d11 := rCz * rCy;
    d12 := rCz * rSy * rSx - rSz * rCx;
    d13 := rCz * rSy * rCx + rSz * rSx;
    d21 := rSz * rCy;
    d22 := rSz * rSy * rSx + rCz * rCx;
    d23 := rSz * rSy * rCx - rCz * rSx;
    d31 := -rSy;
    d32 := rCy * rSx;
    d33 := rCy * rCx;
    m11 := p11 * d11 + p12 * d21 + p13 * d31;
    m12 := p11 * d12 + p12 * d22 + p13 * d32;
    m21 := p21 * d11 + p22 * d21 + p23 * d31;
    m22 := p21 * d12 + p22 * d22 + p23 * d32;
    m31 := p31 * d11 + p32 * d21 + p33 * d31;
    m32 := p31 * d12 + p32 * d22 + p33 * d32;
    m33 := p31 * d13 + p32 * d23 + p33 * d33;
    rSy2 := CLAMP(-m31, -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
    m_stApp[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
    IF rCosY2 > 1.0E-6 THEN
        m_stApp[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(m32, m33, 0)));
        m_stApp[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(m21, m11, 0)));
    ELSE
        m_stApp[4] := 0.0;
        m_stApp[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-m12, m22, 0)));
    END_IF
END_IF

IF (ABS(m_stOff.rDepDrx) <= 1.0E-6) AND (ABS(m_stOff.rDepDry) <= 1.0E-6) AND (ABS(m_stOff.rDepDrz) <= 1.0E-6) THEN
    m_stDep[4] := m_stPt[4];
    m_stDep[5] := m_stPt[5];
    m_stDep[6] := m_stPt[6];
ELSE
    rSx := SIN(DEG_TO_RAD(m_stOff.rDepDrx));
    rCx := COS(DEG_TO_RAD(m_stOff.rDepDrx));
    rSy := SIN(DEG_TO_RAD(m_stOff.rDepDry));
    rCy := COS(DEG_TO_RAD(m_stOff.rDepDry));
    rSz := SIN(DEG_TO_RAD(m_stOff.rDepDrz));
    rCz := COS(DEG_TO_RAD(m_stOff.rDepDrz));
    d11 := rCz * rCy;
    d12 := rCz * rSy * rSx - rSz * rCx;
    d13 := rCz * rSy * rCx + rSz * rSx;
    d21 := rSz * rCy;
    d22 := rSz * rSy * rSx + rCz * rCx;
    d23 := rSz * rSy * rCx - rCz * rSx;
    d31 := -rSy;
    d32 := rCy * rSx;
    d33 := rCy * rCx;
    m11 := p11 * d11 + p12 * d21 + p13 * d31;
    m12 := p11 * d12 + p12 * d22 + p13 * d32;
    m21 := p21 * d11 + p22 * d21 + p23 * d31;
    m22 := p21 * d12 + p22 * d22 + p23 * d32;
    m31 := p31 * d11 + p32 * d21 + p33 * d31;
    m32 := p31 * d12 + p32 * d22 + p33 * d32;
    m33 := p31 * d13 + p32 * d23 + p33 * d33;
    rSy2 := CLAMP(-m31, -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
    m_stDep[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
    IF rCosY2 > 1.0E-6 THEN
        m_stDep[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(m32, m33, 0)));
        m_stDep[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(m21, m11, 0)));
    ELSE
        m_stDep[4] := 0.0;
        m_stDep[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-m12, m22, 0)));
    END_IF
END_IF

THIS.CompBeltTargets(m_stJob.astItems[m_iItem].p3Place,
                     TO_DINT(m_stJob.astItems[m_iItem].iFeedPlace),
                     m_stJob.astItems[m_iItem].stTgt,
                     TRUE);
m_bTrkPl := m_bTrkReq;
