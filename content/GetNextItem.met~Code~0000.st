(* Method: FB_SP_VisionCam.GetNextItem *)

GetNextItem := FALSE;
IF m_iQRd < m_iQCnt THEN
    m_iQRd      := m_iQRd + UINT#1;
    out_iFeed   := m_aiQFeed[m_iQRd];
    out_stItem  := m_astQ[m_iQRd];
    GetNextItem := TRUE;
    IF m_iQRd >= m_iQCnt THEN
        m_iQCnt := UINT#0;
        m_iQRd  := UINT#0;
    END_IF
ELSE
    m_iQCnt := UINT#0;
    m_iQRd  := UINT#0;
END_IF
