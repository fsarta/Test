(* Method: FB_SP_VisionCam.HarvestFromDrv *)

iGot := SINT#0;
IF NOT bFromEng THEN
    m_bHarvest     := FALSE;
    HarvestFromDrv := SINT#0;
    RETURN;
END_IF

FOR iStep := INT#1 TO c_iHarvMax DO
    IF m_iQCnt >= c_uiOutQMax THEN
        IF stCfg.eDrv = ET_SP_VisionDrv#Cognex THEN
            udiCleared := m_DrvCx.ClearItems();
        ELSIF stCfg.eDrv = ET_SP_VisionDrv#Keyence THEN
            udiCleared := m_DrvKx.ClearItems();
        ELSE
            udiCleared := m_DrvGen.ClearItems();
        END_IF
        m_udiDrop := m_udiDrop + udiCleared;
        EXIT;
    END_IF

    IF stCfg.eDrv = ET_SP_VisionDrv#Cognex THEN
        bHasItem := m_DrvCx.GetItem();
        stVi     := m_DrvCx.out_stItem;
    ELSIF stCfg.eDrv = ET_SP_VisionDrv#Keyence THEN
        bHasItem := m_DrvKx.GetItem();
        stVi     := m_DrvKx.out_stItem;
    ELSE
        bHasItem := m_DrvGen.GetItem();
        stVi     := m_DrvGen.out_stItem;
    END_IF

    IF NOT bHasItem THEN
        EXIT;
    END_IF

    iFeed := DINT#0;
    FOR i := SINT#1 TO c_siFeedsMax DO
        IF (stCfg.astMap[i].iFeed >= DINT#1)
           AND (stCfg.astMap[i].iFeed <= TO_DINT(c_siFeedsMax))
           AND (stVi.p2.Y >= stCfg.astMap[i].rYmin)
           AND (stVi.p2.Y <= stCfg.astMap[i].rYmax) THEN
            iFeed := stCfg.astMap[i].iFeed;
            EXIT;
        END_IF
    END_FOR

    IF iFeed = DINT#0 THEN
        m_udiDrop := m_udiDrop + UDINT#1;
    ELSE
        m_iQCnt            := m_iQCnt + UINT#1;
        m_udiIdGen         := m_udiIdGen + UDINT#1;
        stVi.udiId         := TO_UDINT(m_iCam) * UDINT#1000000 + m_udiIdGen;
        stVi.rBeltPos      := m_arTrigBeltPos[iFeed];
        m_astQ[m_iQCnt]    := stVi;
        m_aiQFeed[m_iQCnt] := iFeed;
        stOut.udiItems     := stOut.udiItems + UDINT#1;
        iGot               := iGot + SINT#1;
    END_IF
END_FOR

m_bHarvest     := FALSE;
HarvestFromDrv := iGot;
