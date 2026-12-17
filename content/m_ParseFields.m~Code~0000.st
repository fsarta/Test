(* Method: FB_SP_DrvAscii.m_ParseFields *)

m_ParseFields := FALSE;

sTokT  := FUN_SP_TokN(sLine, stCfg.sDelim, stCfg.uiIdxType);
sTokX  := FUN_SP_TokN(sLine, stCfg.sDelim, stCfg.uiIdxX);
sTokY  := FUN_SP_TokN(sLine, stCfg.sDelim, stCfg.uiIdxY);
sTokTh := FUN_SP_TokN(sLine, stCfg.sDelim, stCfg.uiIdxTh);
sTokSc := FUN_SP_TokN(sLine, stCfg.sDelim, stCfg.uiIdxScore);

IF (LEN(sTokT) = INT#0) OR (LEN(sTokX) = INT#0) OR (LEN(sTokY) = INT#0)
   OR (LEN(sTokTh) = INT#0) OR (LEN(sTokSc) = INT#0) THEN
    RETURN;
END_IF

(* Guard numeric conversion against status/error tokens ('ERR', 'NG', 'OK') *)
sC1 := LEFT(sTokT, INT#1);
IF FIND('0123456789', sC1) <= INT#0 THEN RETURN; END_IF
sC1 := LEFT(sTokX, INT#1);
IF FIND('+-0123456789.', sC1) <= INT#0 THEN RETURN; END_IF
sC1 := LEFT(sTokY, INT#1);
IF FIND('+-0123456789.', sC1) <= INT#0 THEN RETURN; END_IF
sC1 := LEFT(sTokTh, INT#1);
IF FIND('+-0123456789.', sC1) <= INT#0 THEN RETURN; END_IF
sC1 := LEFT(sTokSc, INT#1);
IF FIND('+-0123456789.', sC1) <= INT#0 THEN RETURN; END_IF

uiType := TO_UINT(sTokT);
X      := TO_LREAL(sTokX);
Y      := TO_LREAL(sTokY);
Rz     := TO_LREAL(sTokTh);
rSc    := TO_LREAL(sTokSc);

IF (uiType = UINT#0) OR (uiType > c_uiTypesMax) THEN
    RETURN;
END_IF
IF rSc < stCfg.rMinScore THEN
    RETURN;
END_IF

IF stCfg.bThInRad THEN
    Rz := RAD_TO_DEG(Rz);
END_IF

m_stNew.udiId    := UDINT#0;
m_stNew.uiTypeId := uiType;
m_stNew.p2.X    := X;
m_stNew.p2.Y    := Y;
m_stNew.p2.Rz   := NORM_ANGLE_180(Rz);
m_stNew.rZ       := 0.0;
m_stNew.rScore   := rSc;
m_stNew.rWeight  := REAL#0.0;
m_stNew.rBeltPos := m_rTrigBelt;
m_stNew.bTarget  := FALSE;
m_stNew.bValid   := TRUE;
m_ParseFields    := TRUE;
