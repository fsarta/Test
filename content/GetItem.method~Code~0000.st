(* Method: FB_SP_DrvAscii.GetItem *)

IF m_iRd < m_iCnt THEN
    m_iRd      := m_iRd + UINT#1;
    out_stItem := m_astIt[m_iRd];
    GetItem    := TRUE;
    IF m_iRd >= m_iCnt THEN
        bItemsAvail := FALSE;
    END_IF
ELSE
    m_iCnt      := UINT#0;
    m_iRd       := UINT#0;
    bItemsAvail := FALSE;
    GetItem     := FALSE;
END_IF
