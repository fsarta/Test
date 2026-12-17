(* Method: FB_SP_Robot.CompPlaceTargets *)

CompPlaceTargets := TRUE;
stJI             := m_stJob.astItems[m_iItem];
THIS.LoadOff(TO_DINT(stJI.iFeedPlace), stJI.stItem.uiTypeId);
stBase := THIS.CupPose(stJI.p3Place, stJI.uiTool, stJI.uiCup);

rLift := m_stOff.rPtDz;
IF m_bDryRun THEN
    rLift := rLift + stCfg.rZSafe;
END_IF

m_stPt[1] := stBase.X;
m_stPt[2] := stBase.Y;
m_stPt[3] := stBase.Z + rLift;

rSx := SIN(DEG_TO_RAD(stBase.Rx));
rCx := COS(DEG_TO_RAD(stBase.Rx));
rSy := SIN(DEG_TO_RAD(stBase.Ry));
rCy := COS(DEG_TO_RAD(stBase.Ry));
rSz := SIN(DEG_TO_RAD(stBase.Rz));
rCz := COS(DEG_TO_RAD(stBase.Rz));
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
    m_stPt[4] := NORM_ANGLE_180(stBase.Rx);
    m_stPt[5] := NORM_ANGLE_180(stBase.Ry);
    m_stPt[6] := NORM_ANGLE_180(stBase.Rz);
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

THIS.CompBeltTargets(stJI.p3Place, TO_DINT(stJI.iFeedPlace), stJI.stTgt, TRUE);
m_bTrkPl := m_bTrkReq;
