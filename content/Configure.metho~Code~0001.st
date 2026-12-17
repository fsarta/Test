(* Method: FB_SP_VisionCam.Configure *)

Configure := ET_SP_RetCode#Done;
IF (iCam < SINT#1) OR (iCam > c_siCamsMax) THEN
    Configure := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF
IF stIn.eDrv <> ET_SP_VisionDrv#Simulated THEN
    IF (stIn.uiPort = UINT#0) OR (LEN(stIn.sIp) = INT#0) THEN
        Configure := ET_SP_RetCode#ErrParam;
        RETURN;
    END_IF
END_IF

stCfg  := stIn;
m_iCam := iCam;
CASE stCfg.eDrv OF
    ET_SP_VisionDrv#Cognex:
        eRc   := m_DrvCx.Configure(stCfg);
        stCfg := m_DrvCx.stCfg;
    ET_SP_VisionDrv#Keyence:
        eRc   := m_DrvKx.Configure(stCfg);
        stCfg := m_DrvKx.stCfg;
    ET_SP_VisionDrv#GenericTCP:
        eRc   := m_DrvGen.Configure(stCfg);
        stCfg := m_DrvGen.stCfg;
    ELSE
        eRc := ET_SP_RetCode#Done;
END_CASE

IF eRc <> ET_SP_RetCode#Done THEN
    Configure := eRc;
    m_bCfgOk  := FALSE;
    RETURN;
END_IF
m_bInit  := FALSE;
m_bCfgOk := TRUE;
