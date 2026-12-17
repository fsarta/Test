(* Method: FB_SP_DrvAscii.RespComplete *)

RespComplete := FALSE;

IF m_bEndSeen THEN
    RespComplete := TRUE;
    RETURN;
END_IF

IF (LEN(stCfg.sEndTok) > INT#0) AND (FIND(m_sPend, stCfg.sEndTok) > INT#0) THEN
    RespComplete := TRUE;
    RETURN;
END_IF

IF ((LEN(m_sPend) > INT#0) OR (m_iCnt > UINT#0)) AND ((udiTickMs - m_udiLast) >= c_udiVisIdleMs) THEN
    RespComplete := TRUE;
END_IF
