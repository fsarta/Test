(* Method: FB_SP_Robot.CompBeltTargets *)

CompBeltTargets := TRUE;
iFF             := FUN_SP_ClampI(iFeed, DINT#1, TO_DINT(c_siFeeds));
m_iFeedNow      := iFF;
stFr            := m_astBelt[iFF];

(* 1) Evaluate 4-quadrant Static/Tracking Pick x Static/Tracking Place matrix *)
IF NOT stFr.bUsed THEN
	m_bTrkReq := FALSE;
ELSIF bPlaceSel THEN
	m_bTrkReq := ((stFw.g_eTrkMode = SINT#1) OR (stFw.g_eTrkMode = SINT#2) OR (stFw.g_eTrkMode = SINT#3))
				 AND stFw.g_abPlaceTrack[iFF];
ELSE
	m_bTrkReq := ((stFw.g_eTrkMode = SINT#1) OR (stFw.g_eTrkMode = SINT#3))
				 AND (NOT stFw.g_abPickStatic[iFF]);
END_IF

(* Build R_Base = R(stCfg.stBase.Rx, Ry, Rz) *)
matBaseMcsRot := Y_MA_Mat3_RotZYX(stCfg.stBase.Rx, stCfg.stBase.Ry, stCfg.stBase.Rz);

(* 2) Compute PCS belt targets while m_stPt/m_stDep are still in WCS *)
IF m_bTrkReq THEN
	(* Belt CS R_BeltW = R(rRx, rRy, stWorld.rRot) * Rz(-iDir*90) *)
	IF (ABS(stFr.rRx) <= 1.0E-6) AND (ABS(stFr.rRy) <= 1.0E-6) THEN      
        matBeltRot := Y_MA_Mat3_RotZ(stFr.rPhi);
	ELSE
        matSourceRot := Y_MA_Mat3_RotZYX(stFr.rRx, stFr.rRy, stFr.stWorld.rRot);
		rSg := -TO_LREAL(stFr.iDir) * 90.0;        
        matBeltRot := Y_MA_Mat3_PostRotZ(rSg, matSourceRot);
	END_IF

	(* Belt CS origin transformed WCS -> Robot MCS: T_Base^-1 * T_BeltW *)
    m_stBeltOrg := Y_MA_Frame3_TransformPointToLocal(
        stFr.rOrgX,
        stFr.rOrgY,
        stFr.rOrgZ,
        stCfg.stBase.X,
        stCfg.stBase.Y,
        stCfg.stBase.Z,
        matBaseMcsRot
    );
    matResultRot := Y_MA_Mat3_TransposeMultiply(matBaseMcsRot, matBeltRot);
	rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
	m_stBeltOrg.Ry := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
	IF rCosY2 > 1.0E-6 THEN
		m_stBeltOrg.Rx := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
		m_stBeltOrg.Rz := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
	ELSE
		m_stBeltOrg.Rx := 0.0;
		m_stBeltOrg.Rz := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
	END_IF

	(* Anchor object pose in Belt CS at capture *)
	rScale := stFr.stWorld.rScale;
	IF rScale <= 0.0 THEN
		rScale := 1.0;
	END_IF
	IF (ABS(stFr.rRx) <= 1.0E-6) AND (ABS(stFr.rRy) <= 1.0E-6) THEN
		rU            := FUN_SP_InvTrfX(stFr.stWorld, stItem.p2World.X, stItem.p2World.Y);
		m_stObjBelt.X := -stItem.rBeltCap * rScale;
		m_stObjBelt.Y := TO_LREAL(stFr.iDir) * rU * rScale;
		m_stObjBelt.Z := stItem.p2World.Z - stFr.rZBelt;
	ELSE
        m_stObjBelt := Y_MA_Frame3_TransformPointToLocal(
            stItem.p2World.X,
            stItem.p2World.Y,
            stItem.p2World.Z,
            stFr.rOrgX,
            stFr.rOrgY,
            stFr.rOrgZ,
            matBeltRot
        );
	END_IF
    matSourceRot := Y_MA_Mat3_RotZYX(stItem.p2World.Rx, stItem.p2World.Ry, stItem.p2World.Rz);    
    matResultRot := Y_MA_Mat3_TransposeMultiply(matBeltRot, matSourceRot);
	rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
	m_stObjBelt.Ry := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
	IF rCosY2 > 1.0E-6 THEN
		m_stObjBelt.Rx := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
		m_stObjBelt.Rz := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
	ELSE
		m_stObjBelt.Rx := 0.0;
		m_stObjBelt.Rz := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
	END_IF
	m_rEncCap   := stItem.rEncCap;
	m_rSyncDist := stFr.rSyncDist;

	(* Anchor item WCS rotation R_AncW = R(stItemWorld.Rx, Ry, Rz) *)    
    matAnchorPcsRot := Y_MA_Mat3_RotZYX(stItemWorld.Rx, stItemWorld.Ry, stItemWorld.Rz);

	(* m_stApp -> m_stAppBelt (PCS = T_AncW^-1 * T_AppW) *)
    m_stAppBelt := Y_MA_CartesianRefToVector(
        Y_MA_Frame3_TransformPointToLocal(
            m_stApp[1],
            m_stApp[2],
            m_stApp[3],
            stItemWorld.X,
            stItemWorld.Y,
            stItemWorld.Z,
            matAnchorPcsRot
        ));
    matSourceRot := Y_MA_Mat3_RotZYX(m_stApp[4], m_stApp[5], m_stApp[6]);   
    matResultRot := Y_MA_Mat3_TransposeMultiply(matAnchorPcsRot, matSourceRot);
	rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
	m_stAppBelt[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
	IF rCosY2 > 1.0E-6 THEN
		m_stAppBelt[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
		m_stAppBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
	ELSE
		m_stAppBelt[4] := 0.0;
		m_stAppBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
	END_IF

	(* m_stPt -> m_stPtBelt (PCS = T_AncW^-1 * T_PtW) *)
    m_stPtBelt := Y_MA_CartesianRefToVector(
        Y_MA_Frame3_TransformPointToLocal(
            m_stPt[1],
            m_stPt[2],
            m_stPt[3],
            stItemWorld.X,
            stItemWorld.Y,
            stItemWorld.Z,
            matAnchorPcsRot
        ));
    matSourceRot := Y_MA_Mat3_RotZYX(m_stPt[4], m_stPt[5], m_stPt[6]);	
    matResultRot := Y_MA_Mat3_TransposeMultiply(matAnchorPcsRot, matSourceRot);
    rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
	m_stPtBelt[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
	IF rCosY2 > 1.0E-6 THEN
		m_stPtBelt[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
		m_stPtBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
	ELSE
		m_stPtBelt[4] := 0.0;
		m_stPtBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
	END_IF

	(* m_stDep -> m_stDepBelt (PCS = T_AncW^-1 * T_DepW) *)
    m_stDepBelt := Y_MA_CartesianRefToVector(
        Y_MA_Frame3_TransformPointToLocal(
            m_stDep[1],
            m_stDep[2],
            m_stDep[3],
            stItemWorld.X,
            stItemWorld.Y,
            stItemWorld.Z,
            matAnchorPcsRot
        ));
    matSourceRot := Y_MA_Mat3_RotZYX(m_stDep[4], m_stDep[5], m_stDep[6]);
    matResultRot := Y_MA_Mat3_TransposeMultiply(matAnchorPcsRot, matSourceRot);
	rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
    rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
	m_stDepBelt[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
	IF rCosY2 > 1.0E-6 THEN
		m_stDepBelt[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
		m_stDepBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
	ELSE
		m_stDepBelt[4] := 0.0;
		m_stDepBelt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
	END_IF
END_IF

(* 3) Transform WCS path targets -> Robot MCS via stCfg.stBase (T_Base^-1 * T_W) *)
matSourceRot := Y_MA_Mat3_RotZYX(m_stApp[4], m_stApp[5], m_stApp[6]);
m_stApp := Y_MA_CartesianRefToVector(
    Y_MA_Frame3_TransformPointToLocal(
        m_stApp[1],
        m_stApp[2],
        m_stApp[3],
        stCfg.stBase.X,
        stCfg.stBase.Y,
        stCfg.stBase.Z,
        matBaseMcsRot
    ));
matResultRot := Y_MA_Mat3_TransposeMultiply(matBaseMcsRot, matSourceRot);
rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
m_stApp[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
IF rCosY2 > 1.0E-6 THEN
	m_stApp[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
	m_stApp[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
ELSE
	m_stApp[4] := 0.0;
	m_stApp[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
END_IF

matSourceRot := Y_MA_Mat3_RotZYX(m_stPt[4], m_stPt[5], m_stPt[6]);
m_stPt := Y_MA_CartesianRefToVector(
    Y_MA_Frame3_TransformPointToLocal(
        m_stPt[1],
        m_stPt[2],
        m_stPt[3],
        stCfg.stBase.X,
        stCfg.stBase.Y,
        stCfg.stBase.Z,
        matBaseMcsRot
    ));
matResultRot := Y_MA_Mat3_TransposeMultiply(matBaseMcsRot, matSourceRot);
rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
m_stPt[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
IF rCosY2 > 1.0E-6 THEN
	m_stPt[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
	m_stPt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
ELSE
	m_stPt[4] := 0.0;
	m_stPt[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
END_IF
    
matSourceRot := Y_MA_Mat3_RotZYX(m_stDep[4], m_stDep[5], m_stDep[6]);
m_stDep := Y_MA_CartesianRefToVector(
    Y_MA_Frame3_TransformPointToLocal(
        m_stDep[1],
        m_stDep[2],
        m_stDep[3],
        stCfg.stBase.X,
        stCfg.stBase.Y,
        stCfg.stBase.Z,
        matBaseMcsRot
    ));
matResultRot := Y_MA_Mat3_TransposeMultiply(matBaseMcsRot, matSourceRot);
rSy2 := CLAMP(-matResultRot[3][1], -1.0, 1.0);
rCosY2 := SQRT(MAX(0.0, 1.0 - rSy2 * rSy2));
m_stDep[5] := NORM_ANGLE_180(RAD_TO_DEG(ASIN(rSy2)));
IF rCosY2 > 1.0E-6 THEN
	m_stDep[4] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[3][2], matResultRot[3][3], 0)));
	m_stDep[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(matResultRot[2][1], matResultRot[1][1], 0)));
ELSE
	m_stDep[4] := 0.0;
	m_stDep[6] := NORM_ANGLE_180(RAD_TO_DEG(ATAN2(-matResultRot[1][2], matResultRot[2][2], 0)));
END_IF

IF NOT m_bTrkReq THEN
	m_stAppBelt := m_stApp;
	m_stPtBelt  := m_stPt;
	m_stDepBelt := m_stDep;
END_IF
