(* Method: FB_SP_Socket.RxCount *)

IF m_bPend THEN
    RxCount := m_uiRxLen;
ELSE
    RxCount := UINT#0;
END_IF
