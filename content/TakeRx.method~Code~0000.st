(* Method: FB_SP_Socket.TakeRx *)

TakeRx := m_bPend;
IF m_bPend THEN
    m_bPend   := FALSE;
    m_uiRxLen := UINT#0;
END_IF
