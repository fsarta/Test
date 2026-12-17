(* Method: FB_SP_VisionCam.InjectItem *)

IF (iFeed < SINT#1) OR (iFeed > c_siFeedsMax) THEN
    InjectItem := ET_SP_RetCode#ErrParam;
    RETURN;
END_IF
IF m_iQCnt >= c_uiOutQMax THEN
    InjectItem := ET_SP_RetCode#ErrFull;
    RETURN;
END_IF

m_iQCnt               := m_iQCnt + UINT#1;
m_udiIdGen            := m_udiIdGen + UDINT#1;
m_astQ[m_iQCnt]       := stVi;
m_astQ[m_iQCnt].udiId := TO_UDINT(m_iCam) * UDINT#1000000 + m_udiIdGen;
m_astQ[m_iQCnt].bValid := TRUE;
m_aiQFeed[m_iQCnt]    := TO_DINT(iFeed);
stOut.udiItems        := stOut.udiItems + UDINT#1;
InjectItem            := ET_SP_RetCode#Done;
