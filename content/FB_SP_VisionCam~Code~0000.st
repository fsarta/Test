(* POU: FB_SP_VisionCam *)

m_bTrigPulse := FALSE;
m_bDrvErr    := FALSE;

IF NOT (m_bCfgOk AND bEnable) THEN
    stOut.eState       := ET_SP_VisionState#Offline;
    stOut.bConn        := FALSE;
    stOut.bTrigPending := FALSE;
    bTrigOut           := FALSE;
    m_uiTrigHold       := UINT#0;
    THIS.ResetPolicy();
    RETURN;
END_IF

(* 1) Trigger policy engine -------------------------------------------------- *)
THIS.PolicyEngine();

(* 2) Dispatch to configured camera driver ----------------------------------- *)
CASE stCfg.eDrv OF
    ET_SP_VisionDrv#Cognex:
        m_DrvCx(
            bEnable     := TRUE,
            bTrig       := m_bTrigPulse,
            udiTickMs   := udiTickMs,
            rBeltPos    := rBeltPos,
            eState      => stOut.eState,
            bDone       => m_bHarvest,
            bErr        => m_bDrvErr,
            uiErr       => m_uiDrvErr,
            bItemsAvail => ,
            out_stItem  => ,
            stCfg       => ,
            udiRspMs    => m_udiDrvRspMs
        );

    ET_SP_VisionDrv#Keyence:
        m_DrvKx(
            bEnable     := TRUE,
            bTrig       := m_bTrigPulse,
            udiTickMs   := udiTickMs,
            rBeltPos    := rBeltPos,
            eState      => stOut.eState,
            bDone       => m_bHarvest,
            bErr        => m_bDrvErr,
            uiErr       => m_uiDrvErr,
            bItemsAvail => ,
            out_stItem  => ,
            stCfg       => ,
            udiRspMs    => m_udiDrvRspMs
        );

    ET_SP_VisionDrv#GenericTCP:
        m_DrvGen(
            bEnable     := TRUE,
            bTrig       := m_bTrigPulse,
            udiTickMs   := udiTickMs,
            rBeltPos    := rBeltPos,
            eState      => stOut.eState,
            bDone       => m_bHarvest,
            bErr        => m_bDrvErr,
            uiErr       => m_uiDrvErr,
            bItemsAvail => ,
            out_stItem  => ,
            stCfg       => ,
            udiRspMs    => m_udiDrvRspMs
        );

    ELSE
        stOut.eState  := ET_SP_VisionState#Online;
        m_bHarvest    := FALSE;
        m_udiDrvRspMs := UDINT#0;
END_CASE

IF m_bDrvErr THEN
    stOut.udiErr := stOut.udiErr + UDINT#1;
END_IF
IF m_bHarvest THEN
    stOut.udiRspMs := m_udiDrvRspMs;
    THIS.HarvestFromDrv(TRUE);
END_IF

(* 3) Publish runtime status and stretched hardware strobe output ---------- *)
IF m_uiTrigHold > UINT#0 THEN
    bTrigOut     := TRUE;
    m_uiTrigHold := m_uiTrigHold - UINT#1;
ELSE
    bTrigOut := FALSE;
END_IF
stOut.bConn        := (stOut.eState <> ET_SP_VisionState#Offline)
                      AND (stOut.eState <> ET_SP_VisionState#Connecting);
stOut.bTrigPending := m_bTrigReq OR (stOut.eState = ET_SP_VisionState#Triggered);
