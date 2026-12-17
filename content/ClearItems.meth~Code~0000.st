(* Method: FB_SP_DrvAscii.ClearItems *)

IF m_iCnt > m_iRd THEN
    ClearItems := TO_UDINT(m_iCnt - m_iRd);
ELSE
    ClearItems := UDINT#0;
END_IF
m_iCnt      := UINT#0;
m_iRd       := UINT#0;
bItemsAvail := FALSE;
