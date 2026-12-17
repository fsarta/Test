(* Method: FB_SP_DrvCognex.Configure *)

stPres      := stIn;
stPres.eDrv := ET_SP_VisionDrv#Cognex;

IF LEN(stPres.sTrigStr) = INT#0 THEN
    stPres.sTrigStr := 'TRIG';
END_IF
IF LEN(stPres.sDelim) = INT#0 THEN
    stPres.sDelim := ',';
END_IF
IF stPres.uiIdxType  = UINT#0 THEN stPres.uiIdxType  := UINT#1; END_IF
IF stPres.uiIdxX     = UINT#0 THEN stPres.uiIdxX     := UINT#2; END_IF
IF stPres.uiIdxY     = UINT#0 THEN stPres.uiIdxY     := UINT#3; END_IF
IF stPres.uiIdxTh    = UINT#0 THEN stPres.uiIdxTh    := UINT#4; END_IF
IF stPres.uiIdxScore = UINT#0 THEN stPres.uiIdxScore := UINT#5; END_IF
IF stPres.uiMaxItems = UINT#0 THEN
    stPres.uiMaxItems := c_uiVisMax;
END_IF

stCfg     := stPres;
eRc       := m_Eng.Configure(stPres);
Configure := eRc;
